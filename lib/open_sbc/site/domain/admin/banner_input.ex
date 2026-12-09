defmodule OpenSbc.Site.Domain.Admin.BannerInput do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text
  alias OpenSbc.Site.Domain.Admin.Input
  alias OpenSbc.Site.Domain.Banner

  @message_max 500
  @link_max 500
  @label_max 60
  @default_label "Read more"

  @type attrs :: %{
          message: String.t(),
          level: String.t(),
          link_url: String.t() | nil,
          link_label: String.t() | nil
        }

  @spec parse(map()) :: {:ok, attrs()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def parse(params) when is_map(params) do
    message = Text.line(Map.get(params, "message"))
    link_url = Text.line(Map.get(params, "link_url"))
    link_label = Text.line(Map.get(params, "link_label"))

    errors =
      Enum.reject(
        [message_error(message), link_error(link_url), label_error(link_label)],
        &is_nil/1
      )

    case errors do
      [] ->
        {:ok,
         %{
           message: message,
           level: Input.choice(Map.get(params, "level"), Banner.levels(), "info"),
           link_url: Text.blank_to_nil(link_url),
           link_label: label(link_url, link_label)
         }}

      _errors ->
        {:error, {:invalid, errors}}
    end
  end

  @spec level_options() :: [{String.t(), String.t()}]
  def level_options,
    do: [{"Information", "info"}, {"Warning", "warning"}, {"Critical", "critical"}]

  defp message_error(""), do: {:message, "Write the banner message."}

  defp message_error(message) do
    if Text.too_long?(message, @message_max),
      do: {:message, Text.too_long_message(@message_max)}
  end

  defp link_error(""), do: nil

  defp link_error(link_url) do
    cond do
      Text.too_long?(link_url, @link_max) -> {:link_url, Text.too_long_message(@link_max)}
      Text.web_address(link_url) == :error -> {:link_url, Text.web_address_message()}
      true -> nil
    end
  end

  defp label_error(link_label) do
    if Text.too_long?(link_label, @label_max),
      do: {:link_label, Text.too_long_message(@label_max)}
  end

  defp label("", _link_label), do: nil
  defp label(_link_url, ""), do: @default_label
  defp label(_link_url, link_label), do: link_label
end
