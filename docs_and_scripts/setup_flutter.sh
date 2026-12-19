#!/bin/bash
cat << 'EOF' > /etc/profile.d/flutter.sh
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=/home/webintez-api-kklive/android-sdk
export ANDROID_SDK_ROOT=/home/webintez-api-kklive/android-sdk
export PATH=$PATH:/home/webintez-api-kklive/flutter/bin:/home/webintez-api-kklive/android-sdk/cmdline-tools/latest/bin:/home/webintez-api-kklive/android-sdk/platform-tools
EOF
chmod +x /etc/profile.d/flutter.sh
grep -q 'flutter' /root/.bashrc || echo 'source /etc/profile.d/flutter.sh' >> /root/.bashrc
grep -q 'flutter' /home/dipak/.bashrc || echo 'source /etc/profile.d/flutter.sh' >> /home/dipak/.bashrc

git config --global --add safe.directory /home/webintez-api-kklive/flutter
git config --global --add safe.directory /home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo

# Configure flutter to use the transferred android-sdk and java
/home/webintez-api-kklive/flutter/bin/flutter config --android-sdk /home/webintez-api-kklive/android-sdk
/home/webintez-api-kklive/flutter/bin/flutter config --jdk-dir /usr/lib/jvm/java-17-openjdk-amd64

/home/webintez-api-kklive/flutter/bin/flutter --version
