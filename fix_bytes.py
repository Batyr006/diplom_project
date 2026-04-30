import sys

path = 'lib/ui/screens/topics/topic_quiz_screen.dart'

with open(path, 'rb') as f:
    raw = f.read()

# Map of corrupted byte sequences -> correct byte sequences
replacements_bytes = {
    # 'Excellent! 🔥' - the emoji part is corrupt
    b"Excellent! \xd1\x80\xd1\x9f\xe2\x80\x9d\xd2\x90": b"Excellent! \xf0\x9f\x94\xa5",
    # 'Good! 👍' - emoji part
    b"Good! \xd1\x80\xd1\x9f\xe2\x80\x98\xd0\x8c": b"Good! \xf0\x9f\x91\x8d",
    # 'Need review 📚' - emoji part
    b"Need review \xd1\x80\xd1\x9f\xe2\x80\x9d\xd1\x99": b"Need review \xf0\x9f\x93\x9a",
    # 'Дұрыс' (Correct in Kazakh)
    b"\xd0\xa0\xe2\x80\x9d\xd0\xa2\xc2\xb1\xd0\xa1\xd0\x82\xd0\xa1\xe2\x80\xb9\xd0\xa1\xd0\x83": b"\xd0\x94\xd2\xb1\xd1\x80\xd1\x8b\xd1\x81",
    # 'Барлығы' (Total in Kazakh)
    b"\xd0\xa0\xe2\x80\x98\xd0\xa0\xc2\xb0\xd0\xa1\xd0\x82\xd0\xa0\xc2\xbb\xd0\xa1\xe2\x80\xb9\xd0\xa2\xe2\x80\x9c\xd0\xa1\xe2\x80\xb9": b"\xd0\x91\xd0\xb0\xd1\x80\xd0\xbb\xd1\x8b\xd2\x93\xd1\x8b",
}

for old, new in replacements_bytes.items():
    if old in raw:
        raw = raw.replace(old, new)
        sys.stdout.buffer.write(b"Fixed bytes: " + new + b"\n")
    else:
        sys.stdout.buffer.write(b"Not found: " + old + b"\n")

with open(path, 'wb') as f:
    f.write(raw)
sys.stdout.buffer.write(b"Done!\n")
