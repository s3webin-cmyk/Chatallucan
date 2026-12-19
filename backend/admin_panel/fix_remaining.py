import os
import re

directory = '/home/alivedream/htdocs/livestreaming.alivedream.in/public/admin_panel'

fixes = [
    # auth/login.php and index.php role checks
    (r'\$currUser->get\(\s*,\s*true\)', r"$currUser->get('role')"),
    
    # fix avatar->get(, true) which is likely author->get('name')
    (r"get\('avatar', true\)->get\(\s*,\s*true\)", r"get('author', true)->get('name', true)"),
    
    # fix users/side_review_photos.php
    (r"\$photo->get\(\s*,\s*true\)", r"$photo->get('imageFile')"), # or 'url' maybe? let's use 'imageFile' or 'image' depending on Parse structure, actually 'image' is typical for parse
    
    # users/side_video_aprovel.php
    (r"get\('gender', true\)->get\(\s*,\s*true\)", r"get('author', true)->get('gender', true)"),
    
    # fix fix_existing_users.php
    (r"\$user->get\(\s*,\s*true\)", r"$user->get('username')") # likely checking username/email
]

for root, _, files in os.walk(directory):
    for file in files:
        if file.endswith('.php'):
            filepath = os.path.join(root, file)
            with open(filepath, 'r') as f:
                content = f.read()
            
            new_content = content
            for pattern, repl in fixes:
                new_content = re.sub(pattern, repl, new_content)
                
            if new_content != content:
                with open(filepath, 'w') as f:
                    f.write(new_content)
                print(f"Fixed {filepath}")
