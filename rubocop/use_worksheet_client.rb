module RuboCop
  module Cop
    module Guardrails
      class UseWorksheetClient < Base
        MSG = "Fetch worksheets with WorksheetClient#fetch. It returns WorksheetData in dollars."

        def_node_matcher :raw_client?, <<~PATTERN
          {
            (const (const {nil? cbase} :WorksheetVendor) :Client)
            (const (const {nil? cbase} :Net) :HTTP)
            (const {nil? cbase} {:Faraday :HTTParty})
          }
        PATTERN

        def on_const(node)
          add_offense(node) if raw_client?(node)
        end
      end
    end
  end
end
