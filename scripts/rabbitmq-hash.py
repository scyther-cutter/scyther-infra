#!/usr/bin/env python3
import base64
import hashlib
import json
import sys

query = json.load(sys.stdin)
salt = base64.b64decode(query["salt"])
digest = hashlib.sha256(salt + query["password"].encode()).digest()
json.dump({"hash": base64.b64encode(salt + digest).decode()}, sys.stdout)
