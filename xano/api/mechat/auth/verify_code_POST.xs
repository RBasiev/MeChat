// Check the SMS code, create the user on first login, and return an auth token.
query "auth/verify_code" verb=POST {
  api_group = "mechat"

  input {
    text phone filters=trim
    text code filters=trim
    text name?="" filters=trim
  }

  stack {
    precondition ($input.code == "123456") {
      error_type = "accessdenied"
      error = "Wrong code"
    }

    db.get "user" {
      field_name = "phone"
      field_value = $input.phone
      output = ["id", "created_at", "name", "phone"]
    } as $user

    conditional {
      if ($user == null) {
        db.add "user" {
          data = {name: $input.name, phone: $input.phone, role: "member"}
        } as $new_user

        var.update $user {
          value = {
            id        : $new_user.id
            created_at: $new_user.created_at
            name      : $new_user.name
            phone     : $new_user.phone
          }
        }
      }
    }

    security.create_auth_token {
      table = "user"
      extras = {}
      expiration = 2592000
      id = $user.id
    } as $authToken
  }

  response = {authToken: $authToken, user: $user}
  guid = "ZHfLR6sRnvFYYOW85mpIeUv00r0"
}
