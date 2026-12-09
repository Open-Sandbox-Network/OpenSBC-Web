defmodule OpenSbc.Directory.Domain.SourceLinkRules do
  @moduledoc false

  alias OpenSbc.Directory.Domain.SandboxSummary
  alias OpenSbc.Input.Domain.Text

  @max_links 10
  @max_url_length 255
  @max_label_length 60

  @spec max_links() :: pos_integer()
  def max_links, do: @max_links

  @spec can_manage?(SandboxSummary.t()) :: boolean()
  def can_manage?(%SandboxSummary{viewer_is_staff: true}), do: true

  def can_manage?(%SandboxSummary{viewer_owns: true, owner: %{publishing_suspended: false}}),
    do: true

  def can_manage?(%SandboxSummary{}), do: false

  @spec clean(term(), term()) ::
          {:ok, %{url: String.t(), label: String.t() | nil}}
          | {:error, {:invalid, [{:url | :label, String.t()}]}}
  def clean(url, label) do
    url = Text.line(url)
    label = Text.line(label)

    errors =
      Enum.reject(
        [
          url_error(url),
          label_error(label)
        ],
        &is_nil/1
      )

    case errors do
      [] -> {:ok, %{url: url, label: if(label != "", do: label)}}
      errors -> {:error, {:invalid, errors}}
    end
  end

  @spec full_message() :: String.t()
  def full_message,
    do: "This sandbox already lists #{@max_links} links. Remove one before you add another."

  @spec duplicate_message() :: String.t()
  def duplicate_message, do: "That link is already listed."

  defp url_error(""), do: {:url, "Enter a link to a repository or an account."}

  defp url_error(url) do
    if Text.too_long?(url, @max_url_length),
      do: {:url, "Use #{@max_url_length} characters or fewer for the link."}
  end

  defp label_error(label) do
    if Text.too_long?(label, @max_label_length),
      do: {:label, "Use #{@max_label_length} characters or fewer for the label."}
  end
end
