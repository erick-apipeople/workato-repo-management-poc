require_relative 'module-maker'
require_relative 'actions/execute-greeting/module'
require_relative 'connection/connection'
require_relative 'connection/test/execute-test'

modules = Workato::Connector::Sdk::Connector.merge_modules([@execute_greeting_module])

connector = {
  title: 'Workato Connector Version Management POC',
  secure_tunnel: true,
  connection: @connection,
  test: @execute_connection_test,

  object_definitions: {
    **modules[:object_definitions]
  },
  actions: {
    **modules[:actions]
  },
  methods: {
    **modules[:methods]
  },
  pick_lists: {
    **modules[:pick_lists]
  }
}

%i[object_definitions methods pick_lists actions].each do |k|
  p connector[k]
end

connector
