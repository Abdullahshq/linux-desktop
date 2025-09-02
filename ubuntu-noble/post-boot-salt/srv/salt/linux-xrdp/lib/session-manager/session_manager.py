
import os
import subprocess
import pprint
import re
import time
from collections import defaultdict

from flask import Flask, Response, request, jsonify
from flask_socketio import SocketIO
from flask_api import status

app = Flask(__name__)
socketio = SocketIO(app)

nfs_mount_regexp = re.compile(r'(\S+?)\.\S+?:/homes/([^/]+) on (\S.+) type nfs')

@app.route('/logoff-session/<string:username>')
def logoff_session(username):
    nfs_users = get_nfs_mounts()
    if not nfs_users[username]:
        return jsonify({'success': False, 'reason': 'user not logged in currently'})

    print("starting logoff-session: %s"%(username))
    logoff_cmdline = "sudo -u %s xcmds-as-user.sh logout-user.sh"%(username)
    print("running cmd: %s"%(logoff_cmdline))
    logoff_subproc = subprocess.run(logoff_cmdline, shell=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    cmd_output = logoff_subproc.stdout.decode("utf-8")
    if logoff_subproc.returncode != 0:
        print("logoff-session: ERROR: logout-user command failed: %s"%cmd_output)
        return jsonify({'success': False, 'reason': 'logout-user command failed'})
    print(cmd_output)

    # Loop until user is logged off, optionally kill all procs on timeout?
    user_logged_off = False
    time_to_wait_for_logoff = 1
    max_logoff_test_retries = 3
    retry_count = 0
    while not user_logged_off:
        retry_count += 1
        print("... Waiting for %s logoff (attempt: %d)"%(username, retry_count))
        time.sleep(time_to_wait_for_logoff)
        nfs_users = get_nfs_mounts()
        if not nfs_users[username]:
            user_logged_off = True
        elif retry_count > max_logoff_test_retries:
            print("User %s home dir still active!"%(username))
            return jsonify({'success': False, 'reason': "User's home directory is still active. Logoff probably failed."})

    print("success logoff-session: %s"%(username))
    return jsonify({'success': True})

@app.route('/current-sessions')
def current_sessions():
    #response_json = {}
    response_json = get_nfs_mounts()
    return jsonify(response_json)


def get_nfs_mounts():
    nfs_users = defaultdict(dict)
    with subprocess.Popen(['mount'], stdout=subprocess.PIPE) as mount_cmd:
      for rawline_output in mount_cmd.stdout:
        line = rawline_output.decode("utf-8")
        nfs_match = nfs_mount_regexp.match(line)
        if nfs_match:
            nfs_server = nfs_match.group(1)
            username = nfs_match.group(2)
            local_dir = nfs_match.group(3)

            #print("Parsed: %s :: %s on %s"%(nfs_server, username, local_dir))
            nfs_users[username] = {'nfs_server': nfs_server, 'username': username, 'local_dir': local_dir}
    return nfs_users
