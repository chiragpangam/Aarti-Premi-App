void main() {
  int i;
  List<Map<String, dynamic>> friends = [
    {"name": "yash", "age": 20, "city": "kankavli", "isStudent": true},
    {"name": "chinmay", "age": 21, "city": "mumbai", "isStudent": true},
    {"name": "devang", "age": 22, "city": "goa", "isStudent": false},
  ];

  for (i = 0; i < friends.length; i++) {
    print(friends[i]["name"]);
  }
}
