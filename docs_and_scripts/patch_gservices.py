import json, copy, shutil
p = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/android/app/google-services.json"
shutil.copy(p, p + ".alivedream.bak")
d = json.load(open(p))
NEW = "in.royproduction.live"
if not any(c["client_info"]["android_client_info"]["package_name"] == NEW for c in d["client"]):
    src = next(c for c in d["client"] if c["client_info"]["android_client_info"]["package_name"] == "com.alivedream.live")
    n = copy.deepcopy(src)
    n["client_info"]["android_client_info"]["package_name"] = NEW
    # Drop OAuth clients bound to the old package/SHA so nothing pretends to be valid for the new app.
    n["oauth_client"] = [o for o in n.get("oauth_client", []) if o.get("client_type") == 3]
    d["client"].append(n)
    json.dump(d, open(p, "w"), indent=2)
print("google-services placeholder ready for", NEW)
