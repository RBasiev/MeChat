// Messages in a chat, oldest first. Pass `since` (ms timestamp) to get only newer ones.
query "messages" verb=GET {
  api_group = "mechat"
  auth = "user"

  input {
    int chat_id
    int since?=0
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

    db.query "message" {
      where = $db.message.chat_id == $input.chat_id && $db.message.created_at > $input.since
      sort = {created_at: "asc"}
    } as $messages
  }

  response = $messages
  guid = "mvG6aIXAiM6jTwoyMUVJAycHvZA"
}
