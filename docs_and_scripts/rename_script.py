import os

def replace_in_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    original = content
    # Common replacements
    content = content.replace('"+ Recharge"', '"+ Request"')
    content = content.replace('Buy Diamonds', 'Request Diamonds')
    content = content.replace('Buy from Sellers', 'Request from Admins')
    content = content.replace('Instant recharge via verified agents', 'Request diamonds from verified app admins')
    content = content.replace('Recharge Rate', 'Diamond Request Rate')
    content = content.replace('Recharge now', 'Request now')
    content = content.replace('TOP RECHARGE', 'TOP REQUESTS')
    content = content.replace('Get exclusive recharge bonus', 'Get exclusive request bonus')
    content = content.replace('Recharge\nBonus', 'Request\nBonus')
    content = content.replace('Recharge Coins', 'Request Coins')

    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)
        return True
    return False

def main():
    changed_files = []
    lib_dir = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib'
    for root, dirs, files in os.walk(lib_dir):
        for file in files:
            if file.endswith('.dart'):
                filepath = os.path.join(root, file)
                if replace_in_file(filepath):
                    changed_files.append(filepath)
    
    print(f"Changed {len(changed_files)} files:")
    for f in changed_files:
        print(f" - {f}")

if __name__ == '__main__':
    main()
