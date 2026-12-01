// Send a message and update the chat's last-message preview.
query "messages" verb=POST {
  api_group = "mechat"
  auth = "user"

  input {
    int chat_id
    text text filters=trim
    text? client_id?
  }

  stack {
    db.get "chat" {
      field_name = "id"
      field_value = $input.chat_id
    } as $chat

    precondition ($chat != null && ($chat.user1_id == $auth.id || $chat.user2_id == $auth.id)) {
      error_type = "accessdenied"
      error = "Access denied"
    }

    precondition (($input.text|strlen) > 0) {
      error_type = "inputerror"
      error = "Message text is empty"
    }

    db.add "message" {
      data = {
        chat_id  : $input.chat_id
        sender_id: $auth.id
        text     : $input.text
        client_id: $input.client_id
      }
    } as $message

    db.edit "chat" {
      field_name = "id"
      field_value = $input.chat_id
      data = {
        last_message_text: $message.text
        last_message_at  : $message.created_at
      }
    } as $updated_chat
  }

  response = $message
  guid = "Gg1M6d8Gmij80wNN6wYjjIm7nFI"
}
