defmodule OpenSbcWeb.ReviewController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Protection.Application.VerifyHuman
  alias OpenSbc.Reviews.Application.{DeleteReview, ListSandboxReviews, SaveReview}
  alias OpenSbc.Reviews.Domain.{Review, ReviewFilter}
  alias OpenSbcWeb.ClientAddress

  @review_fields ~w(rating title body pros cons personal_experience)

  def index(conn, %{"slug" => slug} = params) do
    case ListSandboxReviews.call(slug, conn.assigns.viewer, params) do
      {:ok, page} -> render_index(conn, page, own_review_form(page.own_review), nil, false)
      {:error, :not_found} -> not_found(conn)
    end
  end

  def save(conn, %{"slug" => slug} = params) do
    submitted = submitted_review(params)

    with :ok <- verify_human(conn, params),
         {:ok, sandbox} <- SaveReview.call(slug, conn.assigns.viewer, submitted) do
      conn
      |> put_flash(:info, "Review saved.")
      |> redirect(to: ~p"/sandboxes/#{sandbox.slug}/reviews" <> "#your-review")
    else
      {:error, {:invalid, errors}} ->
        render_with_errors(conn, slug, submitted, errors, nil)

      {:error, {:human_check, message}} ->
        render_with_errors(conn, slug, submitted, [], message)

      {:error, :rate_limited} ->
        render_with_errors(
          conn,
          slug,
          submitted,
          [],
          "You have saved many reviews in the last hour. Try again later."
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  def delete(conn, %{"slug" => slug}) do
    case DeleteReview.call(slug, conn.assigns.viewer) do
      {:ok, sandbox} ->
        conn
        |> put_flash(:info, "Review deleted.")
        |> redirect(to: ~p"/sandboxes/#{sandbox.slug}/reviews")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_with_errors(conn, slug, submitted, errors, notice) do
    case ListSandboxReviews.call(slug, conn.assigns.viewer, %{}) do
      {:ok, page} ->
        conn
        |> put_status(422)
        |> render_index(page, form_for(submitted, "review", errors), notice, true)

      {:error, :not_found} ->
        not_found(conn)
    end
  end

  defp render_index(conn, page, review_form, notice, form_open) do
    sandbox = page.sandbox
    reviews_path = ~p"/sandboxes/#{sandbox.slug}/reviews"

    conn
    |> assign(:captcha, conn.assigns.viewer != nil)
    |> put_page(
      page_title: "Reviews of #{sandbox.name}",
      page_description: "Reviews of #{sandbox.name} on the OpenSBC Index.",
      section: :index,
      canonical_path: reviews_path
    )
    |> render(:index,
      page: page,
      reviews_path: reviews_path,
      return_path: with_query(reviews_path, ReviewFilter.to_params_with_page(page.filter)),
      review_form: review_form,
      form_notice: notice,
      form_open: form_open,
      has_written_review: page.own_review != nil and Review.written?(page.own_review)
    )
  end

  defp verify_human(conn, params) do
    token = if is_binary(params["cf-turnstile-response"]), do: params["cf-turnstile-response"]

    case VerifyHuman.call(token, ClientAddress.ip(conn)) do
      :ok ->
        :ok

      {:error, :unavailable} ->
        {:error, {:human_check, "We could not check that you are human. Try again in a moment."}}

      {:error, _reason} ->
        {:error, {:human_check, "Complete the check that you are human, then save again."}}
    end
  end

  defp submitted_review(params) do
    submitted =
      case params["review"] do
        %{} = review -> review
        _other -> %{}
      end

    Map.new(@review_fields, fn field -> {field, text_value(submitted[field])} end)
  end

  defp text_value(value) when is_binary(value), do: value
  defp text_value(_value), do: ""

  defp own_review_form(nil), do: form_for(Map.new(@review_fields, &{&1, ""}), "review")

  defp own_review_form(%Review{} = review) do
    form_for(
      %{
        "rating" => Integer.to_string(review.rating),
        "title" => review.title || "",
        "body" => review.body || "",
        "pros" => review.pros || "",
        "cons" => review.cons || "",
        "personal_experience" => review.personal_experience || ""
      },
      "review"
    )
  end

  defp with_query(path, params) when map_size(params) == 0, do: path
  defp with_query(path, params), do: path <> "?" <> URI.encode_query(params)
end
