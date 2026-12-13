defmodule OpenSbc.Media.Application.ImageProcessor do
  @moduledoc false

  @type facts :: %{width: pos_integer(), height: pos_integer(), alpha_channel?: boolean()}

  @callback inspect_image(path :: Path.t()) :: {:ok, facts()} | {:error, term()}
  @callback transparent?(path :: Path.t()) :: boolean()
  @callback encode_avif(source :: Path.t(), target :: Path.t()) :: :ok | {:error, term()}

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end

defmodule OpenSbc.Media.Application.MediaStore do
  @moduledoc false

  @callback put(file_name :: String.t(), bytes :: binary()) :: :ok | {:error, term()}
  @callback scratch_path(extension :: String.t()) :: Path.t()

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
