// A 1-to-1 MeChat conversation between two users.
table chat {
  auth = false

  schema {
    int id
    timestamp created_at?=now

    int user1_id {
      table = "user"
    }

    int user2_id {
      table = "user"
    }

    text? last_message_text?
    timestamp? last_message_at?
  }

  index = [
    {type: "primary", field: [{name: "id"}]}
    {type: "btree", field: [{name: "created_at", op: "desc"}]}
    {type: "btree", field: [{name: "user1_id", op: "asc"}]}
    {type: "btree", field: [{name: "user2_id", op: "asc"}]}
    {type: "btree", field: [{name: "last_message_at", op: "desc"}]}
  ]
  guid = "JX2thD1sqn3YK9OHEUmT516lplc"
}
