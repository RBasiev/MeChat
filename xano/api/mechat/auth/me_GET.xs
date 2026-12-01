// The signed-in user.
query "auth/me" verb=GET {
  api_group = "mechat"
  auth = "user"

  input {
  }

  stack {
    db.get "user" {
      field_name = "id"
      field_value = $auth.id
      output = ["id", "created_at", "name", "phone"]
    } as $user
  }

  response = $user
  guid = "ZKqED3ZiQwujopTuJVb5fMxQE9A"
}
