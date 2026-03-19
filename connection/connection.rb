@connection = {
  fields: [
    {
      name: 'username',
      optional: false,
      hint: 'Your username for authentication. Refer to the documentation for more details.'
    },
    {
      name: 'password',
      control_type: 'password',
      optional: false,
      hint: 'Your password for authentication. Refer to the documentation for more details.'
    }
  ],

  authorization: {
    type: 'basic_auth',

    apply: lambda do |connection|
      user(connection['username'])
      password(connection['password'])
    end
  },

  base_uri: lambda do |connection|
    "https://example.com/"
  end
}.freeze
