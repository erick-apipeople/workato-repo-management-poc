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
