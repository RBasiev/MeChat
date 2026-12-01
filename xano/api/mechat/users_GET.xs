// Everyone except the signed-in user. Dev shortcut: later this becomes a lookup by contact phone numbers.
query "users" verb=GET {
  api_group = "mechat"
  auth = "user"

  input {
  }

  stack {
    db.query "user" {
      where = $db.user.id != $auth.id
      sort = {name: "asc"}
      output = ["id", "created_at", "name", "phone"]
    } as $users
  }

  response = $users
  guid = "3QGJMevcYPL4VC7wZqieK_qtJYM"
}
