// Start phone login. For now the code is always 123456; real SMS (Twilio) goes here later.
query "auth/send_code" verb=POST {
  api_group = "mechat"

  input {
    text phone filters=trim
  }

  stack {
    precondition (($input.phone|strlen) > 0) {
      error_type = "inputerror"
      error = "Phone is required"
    }
  }

  response = {ok: true}
  guid = "Y__67adk6ClGHmz6nuG-7TMg62w"
}
