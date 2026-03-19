@execute_greet_by_name = lambda do |_connection, input, _extended_input_schema, _extended_output_schema, _continue|
  puts input["name"]
  { result: "Good day, #{input['name']}" }
end
