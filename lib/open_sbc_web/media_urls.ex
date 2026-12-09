defmodule OpenSbcWeb.MediaUrls do
  @moduledoc false

  @spec url(String.t() | nil) :: String.t() | nil
  def url(nil), do: nil
  def url(file) when is_binary(file), do: "/media/" <> file

  @spec absolute_url(String.t() | nil) :: String.t() | nil
  def absolute_url(nil), do: nil
  def absolute_url(file), do: OpenSbcWeb.Endpoint.url() <> url(file)
end
