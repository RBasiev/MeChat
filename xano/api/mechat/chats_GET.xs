// The signed-in user's chats, most recent message first.
query "chats" verb=GET {
  api_group = "mechat"
  auth = "user"

  input {
  }

  stack {
    db.query "chat" {
      where = $db.chat.user1_id == $auth.id || $db.chat.user2_id == $auth.id
      sort = {last_message_at: "desc"}
    } as $chats
  }

  response = $chats
  guid = "UFomKaWzFp8id0kqlX4gx_X9m9g"
}
