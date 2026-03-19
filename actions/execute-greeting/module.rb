
require_relative 'name/methods/execute-greeting-by-name'
require_relative 'name/object-definitions/input'
require_relative 'name/object-definitions/output'
require_relative 'name/sample_output'
require_relative '../../module-maker'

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