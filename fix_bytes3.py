import sys

path = 'lib/ui/screens/topics/topic_quiz_screen.dart'

with open(path, 'rb') as f:
    raw = f.read()

# 'Need review 📚' - different variant of the emoji encoding
old = b"Need review \xd1\x80\xd1\x9f\xe2\x80\x9c\xd1\x99"
new = b"Need review \xf0\x9f\x93\x9a"

if old in raw:
    raw = raw.replace(old, new)
    print("Fixed: Need review")
else:
    print("Not found!")

with open(path, 'wb') as f:
    f.write(raw)
print("Done!")
