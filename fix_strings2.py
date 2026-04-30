import os

path = 'lib/ui/screens/topics/topic_quiz_screen.dart'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

# All remaining mojibake strings - manually mapped
replacements = {
    # English strings with corrupted emoji
    "english: 'Excellent! \u0440\u045f\"\u0490'": "english: 'Excellent! \U0001f525'",
    "english: 'Good! \u0440\u045f'\u040c'": "english: 'Good! \U0001f44d'",
    "english: 'Need review \u0440\u045f\"\u0459'": "english: 'Need review \U0001f4da'",
    # Kazakh strings
    "kazakh: '\u0420\"\u0422\u00b1\u0421\u0402\u0421\u2039\u0421\u0403'": "kazakh: '\u0414\u04b1\u0440\u044b\u0441'",
    "kazakh: '\u0422\u0459\u0420\u00b0\u0421\u201a\u0420\u00b5'": "kazakh: '\u049a\u0430\u0442\u0435'",
    "kazakh: '\u0420'\u0420\u00b0\u0421\u0402\u0420\u00bb\u0421\u2039\u0422\"\u0421\u2039'": "kazakh: '\u0411\u0430\u0440\u043b\u044b\u0493\u044b'",
}

for old, new in replacements.items():
    if old in content:
        content = content.replace(old, new)
        print(f"Fixed: {old[:40]} -> {new[:40]}")
    else:
        print(f"NOT FOUND: {old[:60]}")

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)
print("Done!")
