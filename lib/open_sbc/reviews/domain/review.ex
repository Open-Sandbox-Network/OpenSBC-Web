defmodule OpenSbc.Reviews.Domain.Review do
  @moduledoc false

  @enforce_keys [:id, :sandbox_id, :user_id, :rating]
  defstruct [
    :id,
    :sandbox_id,
    :user_id,
    :rating,
    :title,
    :body,
    :pros,
    :cons,
    :personal_experience,
    :written_at,
    :author,
    :owner_response,
    featured: false,
    helpful_count: 0,
    viewer_voted: false
  ]

  @type person :: %{
          username: String.t(),
          display_name: String.t() | nil,
          avatar_file: String.t() | nil
        }

  @type response :: %{
          body: String.t(),
          at: DateTime.t() | nil,
          author: person() | nil
        }

  @type t :: %__MODULE__{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          user_id: pos_integer(),
          rating: 1..5,
          title: String.t() | nil,
          body: String.t() | nil,
          pros: String.t() | nil,
          cons: String.t() | nil,
          personal_experience: String.t() | nil,
          written_at: DateTime.t() | nil,
          author: person() | nil,
          owner_response: response() | nil,
          featured: boolean(),
          helpful_count: non_neg_integer(),
          viewer_voted: boolean()
        }

  @spec written?(t()) :: boolean()
  def written?(%__MODULE__{body: body}), do: is_binary(body)

  @spec edited_after_response?(t()) :: boolean()
  def edited_after_response?(%__MODULE__{
        written_at: %DateTime{} = written_at,
        owner_response: %{at: %DateTime{} = responded_at}
      }),
      do: DateTime.compare(written_at, responded_at) == :gt

  def edited_after_response?(_review), do: false

  @spec person_name(person()) :: String.t()
  def person_name(%{display_name: name}) when is_binary(name) and name != "", do: name
  def person_name(%{username: username}), do: username
end
