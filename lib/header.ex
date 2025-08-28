defmodule ExWaylandCodec.Message do

  @doc """
  encodes the header 
  """
  def encode_header(object_id, opcode, size) do
    <<
      object_id::little-unsigned-32,
      opcode::little-unsigned-16,
      size::little-unsigned-16
    >>
  end

  def split_message(message) do


{:ok,{object_id, opcode, size , payload}, rest}
    end 
end
