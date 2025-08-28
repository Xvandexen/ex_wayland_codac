defmodule ExWaylandCodec.MixProject do
  use Mix.Project

  def project do
    [
      app: :ex_wayland_codec,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      elixirc_options: [warnings_as_errors: true]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
    {:saxy, "~> 1.6"},
    {:stream_data, "~> 1.2.0", only: [:test, :dev]}

    ]
  end
end
