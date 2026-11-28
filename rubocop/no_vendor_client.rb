module RuboCop
  module Cop
    module Guardrails
      class NoVendorClient < Base
        MSG = "Route a validated Receipt here. Keep CourierVendor::Client in the webhook adapter."

        def_node_matcher :vendor_client?, "(const (const {nil? cbase} :CourierVendor) :Client)"

        def on_const(node)
          add_offense(node) if vendor_client?(node)
        end
      end
    end
  end
end
