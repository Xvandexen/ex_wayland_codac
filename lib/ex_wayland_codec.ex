defmodule ExWaylandCodec do

 def  get_protocal_map(xml_file_paths), do: ExWaylandCodec.Parser.parse(xml_file_paths)
    

def    encode_message(interface, type, args), do: true



def    decode_message(interface, type, args), do: false

    
  
  end
 
