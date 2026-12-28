defmodule OpenSbc.Support.Domain.TicketInput do
  @moduledoc false

  @subject_limit 160
  @description_limit 8000
  @reply_limit 4000

  def ticket(params) when is_map(params) do
    subject = normalize(params["subject"])
    description = normalize(params["description"])

    errors =
      []
      |> require_text(subject, :subject, "Enter a subject.")
      |> require_text(description, :description, "Describe the issue.")
      |> max_length(subject, @subject_limit, :subject)
      |> max_length(description, @description_limit, :description)

    if errors == [] do
      {:ok,
       %{
         subject: subject,
         description: description,
         public: params["public"] in ["true", "1", "on"],
         diagnostics_consent: params["diagnostics_consent"] in ["true", "1", "on"]
       }}
    else
      {:error, {:invalid, errors}}
    end
  end

  def ticket(_params), do: {:error, {:invalid, [base: "Enter the ticket details."]}}

  def reply(params) when is_map(params) do
    body = normalize(params["body"])

    cond do
      body == "" ->
        {:error, {:invalid, [body: "Enter a reply."]}}

      String.length(body) > @reply_limit ->
        {:error, {:invalid, [body: "Keep replies to 4,000 characters or fewer."]}}

      true ->
        {:ok, body}
    end
  end

  def reply(_params), do: {:error, {:invalid, [body: "Enter a reply."]}}

  defp normalize(value) when is_binary(value), do: String.trim(value)
  defp normalize(_value), do: ""

  defp require_text(errors, "", field, message), do: errors ++ [{field, message}]
  defp require_text(errors, _value, _field, _message), do: errors

  defp max_length(errors, value, limit, field) when is_binary(value) do
    if String.length(value) > limit,
      do: errors ++ [{field, "Keep this to #{limit} characters or fewer."}],
      else: errors
  end

  defp max_length(errors, _value, _limit, _field), do: errors
end
