defmodule OpenSbcWeb.TechnologySuggestionController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Technologies.Application.{
    SuggestTechnology,
    VoteForSuggestion,
    WithdrawSuggestionVote
  }

  alias OpenSbcWeb.{ClientAddress, SandboxTechnologyController}

  def create(conn, %{"slug" => slug} = params) do
    attributes = SandboxTechnologyController.form_params(params, "suggestion")

    result =
      SuggestTechnology.call(
        conn.assigns.viewer,
        slug,
        attributes,
        params["cf-turnstile-response"],
        ClientAddress.ip(conn)
      )

    case result do
      {:ok, %{sandbox_slug: sandbox_slug}} ->
        conn
        |> put_flash(:info, "Suggestion sent. It is listed below.")
        |> redirect(to: suggestions_path(sandbox_slug))

      {:error, {:invalid, errors}} ->
        retry(conn, slug, attributes, errors, nil)

      {:error, :cooling_down} ->
        retry(
          conn,
          slug,
          attributes,
          [],
          "Wait five minutes between suggestions, then send it again."
        )

      {:error, :human_check_failed} ->
        retry(
          conn,
          slug,
          attributes,
          [],
          "Complete the check that you are human, then send it again."
        )

      {:error, :human_check_unavailable} ->
        retry(
          conn,
          slug,
          attributes,
          [],
          "The check that you are human is not available right now. Try again in a few minutes."
        )

      {:error, :suggestions_banned} ->
        retry(conn, slug, attributes, [], "Your suggestion access is suspended.")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def vote(conn, %{"id" => id} = params) do
    conn.assigns.viewer
    |> VoteForSuggestion.call(id)
    |> after_vote(conn, params, "Vote added.")
  end

  def unvote(conn, %{"id" => id} = params) do
    conn.assigns.viewer
    |> WithdrawSuggestionVote.call(id)
    |> after_vote(conn, params, "Vote removed.")
  end

  defp after_vote({:ok, %{sandbox_slug: slug}}, conn, _params, message) do
    conn
    |> put_flash(:info, message)
    |> redirect(to: suggestions_path(slug))
  end

  defp after_vote({:error, {:closed, slug}}, conn, _params, _message) do
    conn
    |> put_flash(:error, "Voting has closed on that suggestion.")
    |> redirect(to: suggestions_path(slug))
  end

  defp after_vote({:error, :rate_limited}, conn, params, _message) do
    conn
    |> put_flash(:error, "You are voting very quickly. Wait a few minutes and try again.")
    |> redirect(to: local_path(params["return_to"], ~p"/technologies"))
  end

  defp after_vote({:error, :forbidden}, conn, _params, _message), do: forbidden(conn)
  defp after_vote({:error, :not_found}, conn, _params, _message), do: not_found(conn)

  defp suggestions_path(slug), do: ~p"/sandboxes/#{slug}/technologies" <> "#suggestions"

  defp retry(conn, slug, attributes, errors, alert) do
    SandboxTechnologyController.render_stack(
      conn,
      slug,
      [
        suggestion_form: SandboxTechnologyController.error_form(attributes, "suggestion", errors),
        suggestion_alert: alert
      ],
      :unprocessable_entity
    )
  end
end
