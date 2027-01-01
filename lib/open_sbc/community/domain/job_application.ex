defmodule OpenSbc.Community.Domain.JobApplication do
  @moduledoc false

  alias OpenSbc.Community.Domain.{TextInput, WebAddress}

  @stages [
    {"received", "Received"},
    {"screening", "Screening"},
    {"interview", "Interview"},
    {"offer", "Offer"},
    {"hired", "Hired"},
    {"rejected", "Rejected"}
  ]

  @max_lengths %{
    candidate_name: 120,
    candidate_email: 254,
    cover_letter: 5000,
    internal_notes: 5000
  }

  def stages, do: @stages
  def stage_options, do: Enum.map(@stages, fn {slug, label} -> {label, slug} end)

  def stage_label(slug) do
    case List.keyfind(@stages, slug, 0) do
      {_slug, label} -> label
      nil -> slug
    end
  end

  def validate_submission(params) when is_map(params) do
    fields =
      TextInput.gather(
        candidate_name:
          TextInput.required_line(
            params["candidate_name"],
            :candidate_name,
            "your name",
            @max_lengths.candidate_name
          ),
        candidate_email: email(params["candidate_email"]),
        resume_url: web_address(params["resume_url"], :resume_url, "your resume link"),
        portfolio_url:
          web_address(params["portfolio_url"], :portfolio_url, "your portfolio link"),
        cover_letter:
          TextInput.required_text(
            params["cover_letter"],
            :cover_letter,
            "your cover letter",
            @max_lengths.cover_letter
          )
      )

    case fields do
      {:ok, validated} -> {:ok, Map.put(validated, :status, "received")}
      error -> error
    end
  end

  def validate_submission(_params), do: validate_submission(%{})

  def validate_review(params) when is_map(params) do
    TextInput.gather(
      status: stage(params["status"]),
      internal_notes:
        TextInput.optional_text(
          params["internal_notes"],
          :internal_notes,
          "internal notes",
          @max_lengths.internal_notes
        )
    )
  end

  def validate_review(_params), do: validate_review(%{})

  defp email(value) do
    with {:ok, email} <-
           TextInput.required_line(
             value,
             :candidate_email,
             "your email address",
             @max_lengths.candidate_email
           ),
         true <- String.match?(email, ~r/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/u) do
      {:ok, String.downcase(email)}
    else
      {:error, _error} = error -> error
      false -> {:error, {:candidate_email, "Enter a valid email address."}}
    end
  end

  defp web_address(value, _field, _label) when value in [nil, ""], do: {:ok, nil}

  defp web_address(value, field, label) do
    case WebAddress.normalise(value, 500) do
      {:ok, normalised} -> {:ok, normalised}
      :error -> {:error, {field, "Enter a valid HTTP or HTTPS link for #{label}."}}
    end
  end

  defp stage(value) do
    if is_binary(value) and List.keymember?(@stages, value, 0) do
      {:ok, value}
    else
      {:error, {:status, "Choose a valid application stage."}}
    end
  end
end
