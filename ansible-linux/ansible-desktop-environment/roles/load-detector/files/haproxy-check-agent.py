#!/usr/bin/python3 -u
# -*- coding: utf-8 -*-

import json
import urllib.request

urlData = "http://localhost:3332/haproxy-check-agent"
urlRequest = urllib.request.urlopen(urlData)
response_data = urlRequest.read()
encoding = urlRequest.info().get_content_charset('utf-8')
loadStats = json.loads(response_data.decode(encoding))

# disable maxconns for now, only needed when we absolutely need to limit
# user sessions, (eg. license or host limitation).
#print(f'{loadStats["LB_admin_state"]} maxconn:{loadStats["maxconns"]} {loadStats["usage_capacity"]}% ')
print(f'{loadStats["LB_admin_state"]} {loadStats["usage_capacity"]}% ')
