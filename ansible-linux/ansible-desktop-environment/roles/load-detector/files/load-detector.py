#!/usr/bin/python3 -u
# -*- coding: utf-8 -*-
 
#========================================================================
#
# load-detector.py 
#
#   Monitors System Load
#
#========================================================================
 
import subprocess
import sys
from os import path
import re
import json
import math
from time import sleep
from http.server import BaseHTTPRequestHandler, HTTPServer
from socketserver import ThreadingMixIn
import threading
from urllib import parse
import xml.etree.ElementTree as ET
from enum import Enum

#------------------------------------------------------------
# Globals
#------------------------------------------------------------

#MEM_PER_USER = 4096
MEM_PER_USER = 2048
HOST_NAME = ""
SERVER_PORT = 3332


#------------------------------------------------------------
# Subs
#------------------------------------------------------------

def roundup( num, roundto=1 ):
    return int( math.ceil(num/roundto)*roundto )

#------------------------------------------------------------
# Classes
#------------------------------------------------------------

class IS_FAILED(Enum):
    """
    IS_FAILED enum class to match up with PRTG
    prtg.standardlookups.yesno.statenookna look up values file.
    """
    NO = 1
    YES = 2
    NA = 3

class LoadDetector():
    def logged_in_users(self):
        ps_output = subprocess.check_output(["ps", "-ef"]).decode()
        users = re.findall(r"^(\S+).+Xorg\s.+xrdp/xorg.conf\s", ps_output, re.MULTILINE)
        #try:
        #  users.remove('root')
        #  users.remove('gdm')
        #except:
        #  pass

        return users

    def detect_ad_health_failed(self):

        ad_health_failed=IS_FAILED.NA

        # XXX: disable checking AD for now.  We need better check on non-RHEL systems.

        ## XXX: todo - detect when we want AD bound or not.
        ## Return NA when we do not want AD bound on host.

        ## Look for current computer account in AD.
        #ad_health_failed=IS_FAILED.YES
        #try:
        #    ad_computer_info = subprocess.check_output("/usr/sbin/adcli testjoin", shell=True).decode()
        #    if re.search(r"Sucessfully validated join to domain (\S+)", ad_computer_info, re.MULTILINE):
        #        ad_health_failed=IS_FAILED.NO
        #    else:
        #        ad_health_failed=IS_FAILED.YES
        #except subprocess.CalledProcessError as e:
        #    print("Failed AD health check:")
        #    print(e.output)
        #    ad_health_failed=IS_FAILED.YES

        return ad_health_failed

    def find_usage_capacity(self):
        LOAD_CAPACITY=[100]
        def update_load_capacity( capacity ):
            if LOAD_CAPACITY[0] > capacity:
                LOAD_CAPACITY[0] = capacity

        #
        # Check if System is about to be rebooted
        #
        if path.exists('/etc/nologin'):
            update_load_capacity( 0 )

        #
        # Check if we want to drain node:
        #
        if path.exists('/etc/apporto-drain-node'):
            update_load_capacity( 0 )
        
        # XXX: make this more dynamic....
        #   it is only used for PRTG sensor monitoring.
        #   normal linux desktops won't need max_conns for haproxy
        #   so, it won't be used normally to limit users.
        max_user_count=15

        return max_user_count, LOAD_CAPACITY[0]

    def get_memory_stats(self):

        free_mem_output = subprocess.check_output("free -m", shell=True).decode()
        m = re.search(r"^Mem:\s+(\d+).+\s+(\d+)$", free_mem_output, re.MULTILINE)
        mem_total = int( m.group(1) )

        mem_unused = int( m.group(2) )
        mem_used = mem_total - mem_unused

        return( mem_total, mem_used, mem_unused)

    def get_LB_admin_state(self):
        lb_state = 'up'; 

        ad_health_failed = self.detect_ad_health_failed()
        if ad_health_failed == IS_FAILED.YES:
            lb_state = 'down'

        return lb_state

class AgentServer(BaseHTTPRequestHandler):
    def do_GET(self):
        stats = self.load_stats()

        parsed_path = parse.urlparse(self.path).path
        print("Received request on: {}".format(parsed_path))

        if re.match(r"/prtg-probe/?.*", parsed_path):
            self.send_prtg_json(stats)
        else:
            self.send_basic_json(stats)

    def send_prtg_json(self, stats):
        prtg_sensor_dict = { 'prtg': { 'result': [] }}

        sensor_result = {
            'channel': 'RDS Users#',
            'value': stats['user_count'],
            'customunit': 'Users',
            'LimitMaxWarning': int(stats['maxconns']*.8),
            'LimitMaxError': stats['maxconns'],
            'LimitMode': 1,
        }
        if stats['user_count'] >= stats['maxconns']:
            sensor_result['warning'] = 1
        prtg_sensor_dict['prtg']['result'].append( sensor_result )

        sensor_result = {
            'channel': 'Capacity Used',
            'value': 100 - stats['usage_capacity'],
            'customunit': '% Used',
            'LimitMaxWarning': 80,
            'LimitMaxError': 100,
            'LimitMode': 1,
        }
        if stats['usage_capacity'] <= 20:
            # Send warning if we are less then 20% capacity left.
            sensor_result['warning'] = 1
        prtg_sensor_dict['prtg']['result'].append( sensor_result )

        sensor_result = {
            'channel': 'AD Binding Failed',
            'value': stats['AD_health_failed'].value,
            'valuelookup': 'prtg.standardlookups.yesno.statenookna',
        }
        prtg_sensor_dict['prtg']['result'].append( sensor_result )

        self.send_response(200)
        self.send_header("Content-type", "application/json")
        self.end_headers()
        self.wfile.write(bytes(json.dumps(prtg_sensor_dict), "utf-8"))

    def send_basic_json(self, stats):

        # Convert any non-json-serializable values
        json_stats = stats
        json_stats['AD_health_failed'] = stats['AD_health_failed'].name

        self.send_response(200)
        self.send_header("Content-type", "application/json")
        self.end_headers()
        self.wfile.write(bytes(json.dumps(json_stats), "utf-8"))

    def load_stats(self):        
        stats = {}

        load_detector = LoadDetector()
        users = load_detector.logged_in_users()
        stats['user_count'] = len(users)

        maxconns, usage_capacity = load_detector.find_usage_capacity()
        stats['maxconns'] = maxconns
        stats['usage_capacity'] = usage_capacity
        if len(users) == 0 and usage_capacity != 0:
            # If no users are logged in and usage_capacity isn't at
            # zero (eg. bad license file, nologin flag), lets indicate max capacity.
            stats['usage_capacity'] = 100

        stats['AD_health_failed'] = load_detector.detect_ad_health_failed()

        mem_total, mem_used, mem_free = load_detector.get_memory_stats()
        stats['mem_total'] = mem_total
        stats['mem_used'] = mem_used
        stats['mem_free'] = mem_free

        stats['LB_admin_state'] = load_detector.get_LB_admin_state()

        return stats


class ThreadingSimpleServer(ThreadingMixIn,HTTPServer):
    pass

#------------------------------------------------------------
# Main
#------------------------------------------------------------

webServer = ThreadingSimpleServer((HOST_NAME, SERVER_PORT), AgentServer)

try:
    webServer.serve_forever()
except KeyboardInterrupt:
    pass
