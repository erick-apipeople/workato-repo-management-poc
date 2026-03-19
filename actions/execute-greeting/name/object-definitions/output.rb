@obj_def_greet_by_name_output = {
  fields: lambda do |_object_definitions, _connection, _config_fields|
      [
        { name: "result", type: "string", control_type: "text", hint: "Result of the print action" }
      ]
    end
}
