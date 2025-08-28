defmodule ExWaylandCodec.Parser do
  def parse(files) when is_list(files) do
    files
    # Parse each file individually
    |> Enum.map(&parse_file/1)
    # Merge all maps into one
    |> Enum.reduce(%{}, &Map.merge(&2, &1))
  end

  def parse(file) when is_binary(file) do
    parse_file(file)
  end

  # Internal helper for parsing one file
  defp parse_file(xml_file_path) do
    {:ok, state} =
      File.stream!(xml_file_path)
      |> Saxy.parse_stream(WaylandXmlHandler, nil)

    state
  end
end
