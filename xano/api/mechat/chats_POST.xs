// Create a 1-to-1 chat with another user, or return the existing one.
query "chats" verb=POST {
  api_group = "mechat"
  auth = "user"

  input {
    int user_id
  }

  stack {
    precondition ($input.user_id != $auth.id) {
      error_type = "inputerror"
      error = "Can't chat with yourself"
    }

    db.get "user" {
      field_name = "id"
      field_value = $input.user_id
      output = ["id"]
    } as $other_user

    precondition ($other_user != null) {
      error_type = "notfound"
      error = "User not found"
    }

    db.query "chat" {
      where = ($db.chat.user1_id == $auth.id && $db.chat.user2_id == $input.user_id) || ($db.chat.user1_id == $input.user_id && $db.chat.user2_id == $auth.id)
      return = {type: "single"}
    } as $chat

    conditional {
      if ($chat == null) {
        db.add "chat" {
          data = {user1_id: $auth.id, user2_id: $input.user_id}
        } as $new_chat

        var.update $chat {
          value = $new_chat
        }
      }
    }
  }

  response = $chat
  guid = "QoZKjLvUsB3jtgIVyi4EZYgnozU"
}
