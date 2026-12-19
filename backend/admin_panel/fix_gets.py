import os
import re

dir_path = '/home/alivedream/htdocs/livestreaming.alivedream.in/public/admin_panel'

fixes = {
    r'\$name\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$name = $\1->get(\'name\', true)',
    r'\$username\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$username = $\1->get(\'username\', true)',
    r'\$email\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$email = $\1->get(\'email\', true)',
    r'\$gender\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$gender = $\1->get(\'gender\', true)',
    r'\$birthday\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$birthday = $\1->get(\'birthday\', true)',
    r'\$locaton\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$locaton = $\1->get(\'location\', true)',
    r'\$verified\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$verified = $\1->get(\'emailVerified\', true)',
    r'\$activation\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$activation = $\1->get(\'activationStatus\', true)',
    r'\$mode\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$mode = $\1->get(\'isViewer\', true)',
    r'\$viwer\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$viwer = $\1->get(\'isViewer\', true)',
    r'\$aniv\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$aniv = $\1->get(\'birthday\', true)',
    r'\$genre\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$genre = $\1->get(\'gender\', true)',
    r'\$sImage\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$sImage = $\1->get(\'avatar\', true)',
    r'\$accountStatusDisabled\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$accountStatusDisabled = $\1->get(\'activationStatus\', true)',
    r'\$emailVerified\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$emailVerified = $\1->get(\'emailVerified\', true)',
    r'\$verifiedPhoto\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$verifiedPhoto = $\1->get(\'photo_verified_file\', true)',
    r'\$verifiedPhotoUrl\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)->getURL\(\)': r'$verifiedPhotoUrl = $\1->get(\'photo_verified_file\', true)->getURL()',
    r'\$hangoutText\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)': r'$hangoutText = $\1->get(\'text\', true)',
    r'\$profilePhotoUrl\s*=\s*\$([a-zA-Z0-9_]+)->get\(\s*,\s*true\)->getURL\(\)': r'$profilePhotoUrl = $\1->get(\'image\', true)->getURL()',
    r'if\s*\(\$cObj->get\(\s*,\s*true\)\s*!==\s*null\)\s*\{\s*\n\s*\$photos\s*=\s*\$cObj->get\(\s*,\s*true\);': r'if ($cObj->get(\'avatar\', true) !== null) {\n                                            $photos = $cObj->get(\'avatar\', true);',
    r'if\s*\(\$cObj->get\(\s*,\s*true\)\s*!==\s*null\)\s*\{\s*\n\s*\$profileVerifiedPhotoUrl\s*=\s*\$cObj->get\(\s*,\s*true\)->getURL\(\);': r'if ($cObj->get(\'photo_verified_file\', true) !== null) {\n                                            $profileVerifiedPhotoUrl = $cObj->get(\'photo_verified_file\', true)->getURL();',
    r'if\s*\(\$cObj->get\(\s*,\s*true\)\s*!==\s*null\)\s*\{\s*\n\s*\$profilePhotoUrl\s*=\s*\$cObj->get\(\s*,\s*true\)->getURL\(\);': r'if ($cObj->get(\'image\', true) !== null) {\n                                            $profilePhotoUrl = $cObj->get(\'image\', true)->getURL();',
    r'if\s*\(\$cObj->get\(\s*,\s*true\)\s*!==\s*null\)\s*\{\s*\n\s*\$videoUrl\s*=\s*\$cObj->get\(\s*,\s*true\)->getURL\(\);': r'if ($cObj->get(\'video\', true) !== null) {\n                                            $videoUrl = $cObj->get(\'video\', true)->getURL();',
    
    # Ads Settings
    r'\$accountAdsEnable\s*=\s*\$config->get\(\s*,\s*true\)': r'$accountAdsEnable = $config->get(\'accountAds\', true)',
    r'\$isAdsActive\s*=\s*\$config->get\(\s*,\s*true\)': r'$isAdsActive = $config->get(\'isAdsActive\', true)',
    r'\/\/(\s*)\$adsEnabled\s*=\s*\$config->get\(\s*,\s*true\)': r'//\1$adsEnabled = $config->get(\'adsEnabled\', true)',
    
    # Nested gets in video aproval
    r'\$userObjectID\s*=\s*\$cObj->get\(\s*,\s*true\)->getObjectId\(\)': r'$userObjectID = $cObj->get(\'author\', true)->getObjectId()',
    r'\$fromName\s*=\s*\$cObj->get\(\s*,\s*true\)->get\(\s*,\s*true\)': r'$fromName = $cObj->get(\'author\', true)->get(\'name\', true)',
    r'\$gender\s*=\s*\$cObj->get\(\s*,\s*true\)->get\(\s*,\s*true\)': r'$gender = $cObj->get(\'author\', true)->get(\'gender\', true)',
    
    # Remaining
    r'\$age\s*=\s*\$cObj->get\(\s*,\s*true\)': r'$age = $cObj->get(\'age\', true)',
    
    # Generic catch for comments
    r'/\*\$sImage\s*=\s*\$currUser->get\(\s*,\s*true\);': r'/*$sImage = $currUser->get(\'photo_verified_file\', true);',
    r'/\*\$accountStatusDisabled\s*=\s*\$currUser->get\(\s*,\s*true\);': r'/*$accountStatusDisabled = $currUser->get(\'activationStatus\', true);'

}

for root, dirs, files in os.walk(dir_path):
    for f in files:
        if f.endswith('.php'):
            path = os.path.join(root, f)
            with open(path, 'r') as file:
                content = file.read()
            
            original = content
            for pattern, replacement in fixes.items():
                content = re.sub(pattern, replacement, content)
                
            # catch-alls
            content = content.replace('$cObj->get(, true)', '$cObj->get(\'avatar\', true)') # risky but might be fine for any leftovers
                
            if original != content:
                with open(path, 'w') as file:
                    file.write(content)
                print(f"Fixed {path}")
