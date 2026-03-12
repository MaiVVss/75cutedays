p = r'C:\Users\Maia\Documents\ppp\flutter_application_1\lib\main.dart'
with open(p, 'r', encoding='utf-8') as f:
    s = f.read()
print('(', s.count('('))
print(')', s.count(')'))
print('[', s.count('['))
print(']', s.count(']'))
print('{', s.count('{'))
print('}', s.count('}'))
