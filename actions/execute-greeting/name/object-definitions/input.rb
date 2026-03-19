@obj_def_greet_by_name_input = {
  fields: lambda do |_object_definitions, _connection, _config_fields|
      [
        { name: "name", type: "string", control_type: "text", optional: false, sticky: true, hint: "Enter the name to print" }
      ]
    end,
}
