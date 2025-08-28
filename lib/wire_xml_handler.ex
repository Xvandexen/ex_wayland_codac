defmodule WaylandXmlHandler do
  @moduledoc """
  This handler generates a map of interface_name => Wayland.Protocol.Interface based on the xml file provided.
  Interface names are converted to atoms for faster lookup.
  """

  @behaviour Saxy.Handler

  # State structure: {path, current_building, completed_interfaces_map}
  # path: list tracking current parsing context
  # current_building: map with current structs being built
  # completed_interfaces_map: map of atom => interface for finished interfaces

  def handle_event(:start_document, _prolog, _state) do
    {:ok, {[], %{}, %{}}}
  end

  def handle_event(:end_document, _data, {_path, _current, completed}) do
    {:ok, completed}
  end

  def handle_event(:start_element, {"protocol", [{"name", "wayland"}]}, state) do
    {:ok, state}
  end

  # Start interface
  def handle_event(
        :start_element,
        {"interface", [{"name", name}, {"version", version}]},
        {[], %{}, completed}
      ) do
    interface = %Wayland.Protocol.Interface{name: name, version: version}
    path = [:interface]
    current = %{interface: interface, request_count: 0, event_count: 0}
    {:ok, {path, current, completed}}
  end

  def handle_event(:end_element, "interface", {[:interface], current, completed}) do
    %{interface: interface} = current
    # Reverse the lists since we were prepending
    fixed_interface = %{interface | 
      requests: Enum.reverse(interface.requests),
      events: Enum.reverse(interface.events),
      enums: Enum.reverse(interface.enums)
    }
    # Convert interface name to atom for the key
    interface_key = String.to_atom(interface.name)
    updated_completed = Map.put(completed, interface_key, fixed_interface)
    {:ok, {[], %{}, updated_completed}}
  end

  # Change request start
  def handle_event(
        :start_element,
        {"request", [{"name", name}]},
        {[:interface], current, completed}
      ) do
    %{request_count: opcode} = current
    request = %Wayland.Protocol.Request{name: name, opcode: opcode}
    path = [:interface, :request]
    updated_current = Map.put(current, :request, request)
    {:ok, {path, updated_current, completed}}
  end

  def handle_event(:end_element, "request", {[:interface, :request], current, completed}) do
    %{interface: interface, request: request, request_count: count, event_count: event_count} = current
    updated_interface = %{interface | requests: [request | interface.requests]}
    updated_current = %{interface: updated_interface, request_count: count + 1, event_count: event_count}
                     |> Map.delete(:request)
    path = [:interface]
    {:ok, {path, updated_current, completed}}
  end

  # Event start:
  def handle_event(
        :start_element,
        {"event", [{"name", name}]},
        {[:interface], current, completed}
      ) do
    %{event_count: opcode} = current
    event = %Wayland.Protocol.Event{name: name, opcode: opcode}
    path = [:interface, :event]
    updated_current = Map.put(current, :event, event)
    {:ok, {path, updated_current, completed}}
  end

  # Event end:
  def handle_event(:end_element, "event", {[:interface, :event], current, completed}) do
    %{interface: interface, event: event, event_count: count, request_count: request_count} = current
    updated_interface = %{interface | events: [event | interface.events]}
    updated_current = %{interface: updated_interface, event_count: count + 1, request_count: request_count}
                     |> Map.delete(:event)
    path = [:interface]
    {:ok, {path, updated_current, completed}}
  end

  # Start enum
  def handle_event(:start_element, {"enum", [{"name", name}]}, {[:interface], current, completed}) do
    enum = %Wayland.Protocol.Enum{name: name}
    path = [:interface, :enum]
    updated_current = Map.put(current, :enum, enum)
    {:ok, {path, updated_current, completed}}
  end

  # End enum - merge into interface.enums
  def handle_event(:end_element, "enum", {[:interface, :enum], current, completed}) do
    %{interface: interface, enum: enum, request_count: request_count, event_count: event_count} = current
    updated_interface = %{interface | enums: [enum | interface.enums]}
    updated_current = %{interface: updated_interface, request_count: request_count, event_count: event_count}
                     |> Map.delete(:enum)
    path = [:interface]
    {:ok, {path, updated_current, completed}}
  end

  # Start arg in request
  def handle_event(
        :start_element,
        {"arg",
         [{"name", name}, {"type", type}, {"interface", interface}, {"summary", _summary}]},
        {[:interface, :request], current, completed}
      ) do
    arg = %Wayland.Protocol.Request.Argument{name: name, type: type, interface: interface}
    %{request: request} = current
    updated_request = %{request | args: [arg | request.args]}
    updated_current = %{current | request: updated_request}
    {:ok, {[:interface, :request], updated_current, completed}}
  end

  # Start arg in event
  def handle_event(
        :start_element,
        {"arg", [{"name", name}, {"type", type}, {"summary", _summary}]},
        {[:interface, :event], current, completed}
      ) do
    arg = %Wayland.Protocol.Event.Argument{name: name, type: type}
    %{event: event} = current
    updated_event = %{event | args: [arg | event.args]}
    updated_current = %{current | event: updated_event}
    {:ok, {[:interface, :event], updated_current, completed}}
  end

  # Start entry in enum
  def handle_event(
        :start_element,
        {"entry", [{"name", name}, {"value", value}, {"summary", _summary}]},
        {[:interface, :enum], current, completed}
      ) do
    entry = %Wayland.Protocol.Enum.Entry{name: name, value: value}
    %{enum: enum} = current
    updated_enum = %{enum | entries: [entry | enum.entries]}
    updated_current = %{current | enum: updated_enum}
    {:ok, {[:interface, :enum], updated_current, completed}}
  end

  # Start description
  def handle_event(:start_element, {"description", _attrs}, {path, current, completed}) do
    description_path = [:description | path]
    {:ok, {description_path, current, completed}}
  end

  # End description
  def handle_event(:end_element, "description", {[:description | rest_path], current, completed}) do
    {:ok, {rest_path, current, completed}}
  end

  # Handle description text content
  def handle_event(:characters, description, {[:description | rest_path], current, completed})
      when description != "" do
    updated_current = add_description(description, rest_path, current)
    {:ok, {[:description | rest_path], updated_current, completed}}
  end

  # Catch-all for unhandled events
  def handle_event(_, _, state) do
    {:ok, state}
  end

  # Add description to the appropriate current struct based on path
  defp add_description(description, [:interface], %{interface: interface} = current) do
    updated_interface = %{interface | description: description}
    %{current | interface: updated_interface}
  end

  defp add_description(description, [:interface, :request], %{request: request} = current) do
    updated_request = %{request | description: description}
    %{current | request: updated_request}
  end

  defp add_description(description, [:interface, :event], %{event: event} = current) do
    updated_event = %{event | description: description}
    %{current | event: updated_event}
  end

  defp add_description(description, [:interface, :enum], %{enum: enum} = current) do
    updated_enum = %{enum | description: description}
    %{current | enum: updated_enum}
  end

  defp add_description(_description, _path, current) do
    # Fallback for unhandled description contexts
    current
  end
end

