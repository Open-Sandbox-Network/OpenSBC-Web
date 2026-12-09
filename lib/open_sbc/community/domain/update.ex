defmodule OpenSbc.Community.Domain.Update do
  @moduledoc false

  alias OpenSbc.Community.Domain.TextInput

  @title_max 200
  @content_max 10_000
  @cooldown_seconds 300
  @edit_grace_seconds 60

  @type fields :: %{title: String.t(), content: String.t(), status: String.t()}

  @spec title_max() :: pos_integer()
  def title_max, do: @title_max

  @spec content_max() :: pos_integer()
  def content_max, do: @content_max

  @spec validate(term()) :: {:ok, fields()} | {:error, {:invalid, [TextInput.field_error()]}}
  def validate(params) when is_map(params) do
    TextInput.gather(
      title: TextInput.required_line(params["title"], :title, "the title", @title_max),
      content: TextInput.required_text(params["content"], :content, "the update", @content_max),
      status: {:ok, status(params["status"])}
    )
  end

  def validate(_params), do: validate(%{})

  @spec status(term()) :: String.t()
  def status("published"), do: "published"
  def status(_value), do: "draft"

  @spec published?(map()) :: boolean()
  def published?(%{status: status}), do: status == "published"

  @spec cooling_down?(DateTime.t() | nil, DateTime.t()) :: boolean()
  def cooling_down?(nil, _now), do: false

  def cooling_down?(%DateTime{} = latest, %DateTime{} = now),
    do: DateTime.diff(now, latest) < @cooldown_seconds

  @spec published_at(DateTime.t() | nil, String.t(), DateTime.t()) :: DateTime.t() | nil
  def published_at(existing, "published", now), do: existing || now
  def published_at(existing, _status, _now), do: existing

  @spec creation_action(String.t()) :: String.t()
  def creation_action("published"), do: "publish_update"
  def creation_action(_status), do: "create_update"

  @spec shown_at(map()) :: DateTime.t()
  def shown_at(%{published_at: published_at, inserted_at: inserted_at}),
    do: published_at || inserted_at

  @spec edited?(map()) :: boolean()
  def edited?(%{updated_at: %DateTime{} = updated_at, inserted_at: %DateTime{} = inserted_at}),
    do: DateTime.diff(updated_at, inserted_at) > @edit_grace_seconds

  def edited?(_update), do: false
end
