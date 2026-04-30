path = 'lib/ui/screens/topics/topic_quiz_screen.dart'

with open(path, 'rb') as f:
    raw = f.read()

b1 = b'\xd1\x80\xd1\x9f\xe2\x80\x9d\xd2\x90'
b2 = b'\xd0\xa0\xe2\x80\x9d\xd0\xa2\xc2\xb1\xd0\xa1\xd0\x82\xd0\xa1\xe2\x80\xb9\xd0\xa1\xd0\x83'
b3 = b'\xd0\xa0\xe2\x80\x98\xd0\xa0\xc2\xb0\xd0\xa1\xd0\x82\xd0\xa0\xc2\xbb\xd0\xa1\xe2\x80\xb9\xd0\xa2\xe2\x80\x9c\xd0\xa1\xe2\x80\xb9'

print('b1:', b1.decode('utf-8', errors='replace'))
print('b2:', b2.decode('utf-8', errors='replace'))
print('b3:', b3.decode('utf-8', errors='replace'))

# Try to decode them as cp1251
try:
    b1_decoded = b1.decode('utf-8').encode('cp1252').decode('utf-8')
    print('b1 cp1252->utf8:', b1_decoded)
except Exception as e:
    print('error:', e)
