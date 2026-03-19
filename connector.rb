# frozen_string_literal: true

require 'workato-connector-sdk'

module APIPeopleBundler
  class MissingRequiredField < StandardError; end

  def make_nrecord_action(config = {})
    required_fields = %i[name title]
    required_fields.each do |rf|
      raise MissingRequiredField, "Missing module #{rf}" if config.empty? || !config.key?(rf) || config[rf].empty?
    end

    action_name = config[:name]
    single_schema = config[:single_schema] || false
    action_record_type_key = "#{action_name}_record_type"

    state = {
      record_types: {},
      methods: {},
      definitions: {},
      pick_lists: {},
      action_pick_list: []
    }

    update_state = lambda do |type_config, type_key = nil, label = nil|
      internal_key = type_key || action_record_type_key

      state[:record_types][internal_key] = type_config
      state[:action_pick_list] << [label, type_key] if label && type_key

      state[:methods].merge!(type_config[:methods] || {})
      state[:pick_lists].merge!(type_config[:pick_lists] || {})
      state[:definitions].merge!(type_config[:definitions] || {})

      prefix = type_key ? "#{action_name}_#{type_key}" : action_name
      state[:definitions]["#{prefix}_input"]  = type_config[:input_definition]  unless type_config[:input_definition].to_h.empty?
      state[:definitions]["#{prefix}_output"] = type_config[:output_definition] unless type_config[:output_definition].to_h.empty?
    end

    get_record_config = lambda { |input|
      key = input['objects'] || state[:record_types].keys.first
      state[:record_types][key]
    }

    resolve_def_key = lambda { |input, suffix|
      objects = input['objects']
      objects ? "#{action_name}_#{objects}_#{suffix}" : "#{action_name}_#{suffix}"
    }

    action_definition = {
      title: config[:title],
      subtitle: config[:subtitle],
      description: config[:description],
      bulk: config[:bulk] || false,
      batch: config[:batch] || false,
      help: config[:help],
      config_fields: if single_schema
                       []
                     else
                       [
                         {
                           name: 'objects',
                           label: 'Object',
                           control_type: 'select',
                           pick_list: action_record_type_key,
                           optional: false
                         }
                       ]
                     end,

      input_fields: lambda { |object_definitions, _connection, config_fields|
        object_definitions[resolve_def_key.call(config_fields, 'input')]
      },

      output_fields: lambda { |object_definitions, _connection, config_fields|
        object_definitions[resolve_def_key.call(config_fields, 'output')]
      },

      execute: lambda { |connection, input, _input_schema, _output_schema|
        call(get_record_config.call(input)[:call_method], connection, input)
      },

      sample_output: lambda { |_connection, input|
        get_record_config.call(input)[:sample_output]
      }
    }

    pick_list = lambda {
      h = {}
      h = h.merge(state[:pick_lists])
      h[action_record_type_key] = lambda do
        state[:action_pick_list]
      end
      h
    }

    if single_schema
      update_state.call(config[:config] || {})
      add_record_type = nil
    else
      add_record_type = lambda do |record_type, label, type_config|
        update_state.call(type_config, record_type, label)
      end
    end

    {
      add_record_type: add_record_type,
      action: lambda {
        actions = {}
        actions[action_name&.downcase&.to_sym] = action_definition
        actions
      },
      object_definitions: -> { state[:definitions] },
      methods: -> { state[:methods] },
      pick_list: pick_list
    }
  end

  def merge_modules(modules)
    modules.each_with_object(
      {
        object_definitions: {},
        actions: {},
        methods: {},
        pick_lists: {}
      }
    ) do |el, acc|
      acc[:object_definitions] = acc[:object_definitions].merge(el[:object_definitions].call)
      acc[:actions] = acc[:actions].merge(el[:action].call)
      acc[:methods] = acc[:methods].merge(el[:methods].call)
      acc[:pick_lists] = acc[:pick_lists].merge(el[:pick_list].call)
    end
  end
end
Workato::Connector::Sdk::Connector.include(APIPeopleBundler)
Workato::Connector::Sdk::Connector.extend(APIPeopleBundler)


@execute_greet_by_name = lambda do |_connection, input, _extended_input_schema, _extended_output_schema, _continue|
  puts input["name"]
  { result: "Good day, #{input['name']}" }
end

@obj_def_greet_by_name_input = {
  fields: lambda do |_object_definitions, _connection, _config_fields|
      [
        { name: "name", type: "string", control_type: "text", optional: false, sticky: true, hint: "Enter the name to print" }
      ]
    end,
}

@obj_def_greet_by_name_output = {
  fields: lambda do |_object_definitions, _connection, _config_fields|
      [
        { name: "result", type: "string", control_type: "text", hint: "Result of the print action" }
      ]
    end
}

# frozen_string_literal: true

@obj_def_greet_by_name_sample_output = { result: "Name printed successfully" }.freeze


@execute_greeting_module = Workato::Connector::Sdk::Connector.make_nrecord_action(
  {
    name: 'PrintName',
    title: "Print Name",
    subtitle: "Prints the provided name input",
    description: lambda do |input, _picklist_label|
      "Print <span class='provider'>name</span> in <span class='provider'>Workato Connector Version Management POC</span>"
    end,

    help: lambda do |_input, _picklist_label|
      {
        body: "This action prints the name provided in the input field. " \
              "Simply enter the name you wish to print and execute the action."
      }
    end
  }
)

@execute_check_module[:add_record_type].call(
  'transaction',
  'Transaction',
  {
    call_method: :execute_transaction_check,
    input_definition: @obj_def_greet_by_name_input,
    output_definition: @obj_def_greet_by_name_output,
    methods: {
      execute_transaction_check: @execute_greet_by_name
    },
    sample_output: @obj_def_greet_by_name_sample_output
  }
)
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

# frozen_string_literal: true

@execute_connection_test = lambda do |connection|
  
end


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
