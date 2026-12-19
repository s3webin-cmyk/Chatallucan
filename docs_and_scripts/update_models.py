import os

def update_model(filepath):
    with open(filepath, 'r') as f:
        content = f.read()

    # If it already has it, skip
    if 'isAppAdmin' in content:
        return

    # Add to class variables
    content = content.replace(
        'bool? _isVerified;',
        'bool? _isVerified;\n  bool? _isAppAdmin;'
    )

    # Add to constructor
    content = content.replace(
        'bool? isVerified,\n  }) {',
        'bool? isVerified,\n    bool? isAppAdmin,\n  }) {'
    )
    content = content.replace(
        '_isVerified = isVerified;\n  }',
        '_isVerified = isVerified;\n    _isAppAdmin = isAppAdmin;\n  }'
    )

    # Add to fromJson
    content = content.replace(
        "_isVerified = json['isVerified'];\n  }",
        "_isVerified = json['isVerified'];\n    _isAppAdmin = json['isAppAdmin'];\n  }"
    )

    # Add to getters
    content = content.replace(
        'bool? get isVerified => _isVerified;',
        'bool? get isVerified => _isVerified;\n  bool? get isAppAdmin => _isAppAdmin;'
    )

    # Add to toJson
    content = content.replace(
        "map['isVerified'] = _isVerified;",
        "map['isVerified'] = _isVerified;\n    map['isAppAdmin'] = _isAppAdmin;"
    )

    with open(filepath, 'w') as f:
        f.write(content)

update_model('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/API_Models/login_model.dart')
# user_profile_model.dart is slightly different, but let's try the same
# We will just write a custom script for it if it fails.
