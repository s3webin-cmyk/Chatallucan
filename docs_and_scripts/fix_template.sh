#!/bin/bash
cp /usr/local/hestia/data/templates/web/nginx/default.tpl /usr/local/hestia/data/templates/web/nginx/node-3000.tpl
cp /usr/local/hestia/data/templates/web/nginx/default.stpl /usr/local/hestia/data/templates/web/nginx/node-3000.stpl

python3 - << 'PYEOF'
for ext in ["tpl", "stpl"]:
    path = f"/usr/local/hestia/data/templates/web/nginx/node-3000.{ext}"
    lines = open(path).readlines()
    out = []
    skip = False
    brace_depth = 0
    for line in lines:
        if "location / {" in line and not skip:
            skip = True
            brace_depth = 1
            out.append("\tlocation / {\n")
            out.append("\t\tproxy_pass         http://127.0.0.1:3000;\n")
            out.append("\t\tproxy_http_version 1.1;\n")
            out.append("\t\tproxy_set_header   Upgrade $http_upgrade;\n")
            out.append("\t\tproxy_set_header   Connection \"upgrade\";\n")
            out.append("\t\tproxy_set_header   Host $host;\n")
            out.append("\t\tproxy_set_header   X-Real-IP $remote_addr;\n")
            out.append("\t\tproxy_set_header   X-Forwarded-For $proxy_add_x_forwarded_for;\n")
            out.append("\t\tproxy_set_header   X-Forwarded-Proto $scheme;\n")
            out.append("\t\tproxy_cache_bypass $http_upgrade;\n")
            out.append("\t\tproxy_read_timeout 300;\n")
            out.append("\t\tproxy_send_timeout 300;\n")
            out.append("\t}\n")
        elif skip:
            brace_depth += line.count('{') - line.count('}')
            if brace_depth <= 0:
                skip = False
        else:
            out.append(line)
    open(path, "w").writelines(out)
PYEOF

/usr/local/hestia/bin/v-rebuild-web-domain dipak api.alivedream.in
nginx -t
