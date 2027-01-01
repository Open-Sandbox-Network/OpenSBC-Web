defmodule OpenSbcWeb.AdvertisingController do
  @moduledoc false

  use OpenSbcWeb, :controller

  alias OpenSbc.Advertising.Application.{AdvertiserWallet, Promotions, StripeCheckout}

  def index(conn, %{"slug" => slug} = params) do
    case Promotions.manage(slug, conn.assigns.viewer) do
      {:ok, view} ->
        wallet = AdvertiserWallet.balance(conn.assigns.viewer.id)

        conn
        |> maybe_checkout_flash(params)
        |> put_page(page_title: "Promote your sandbox · #{view.sandbox.name}", section: :index)
        |> render(
          :index,
          Map.merge(view, %{
            wallet: wallet,
            billing_available: StripeCheckout.available?(),
            billing_required: StripeCheckout.billing_enabled?()
          })
        )

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        not_found(conn)
    end
  end

  def top_up(conn, %{"slug" => slug, "amount_cents" => amount}) do
    with {:ok, _view} <- Promotions.manage(slug, conn.assigns.viewer),
         {:ok, amount_cents} <- positive_amount(amount),
         {:ok, checkout_url} <-
           StripeCheckout.create_topup(
             conn.assigns.viewer.id,
             slug,
             amount_cents,
             Application.fetch_env!(:open_sbc, :public_url) <>
               ~p"/sandboxes/#{slug}/advertising?checkout=success",
             Application.fetch_env!(:open_sbc, :public_url) <>
               ~p"/sandboxes/#{slug}/advertising?checkout=cancelled"
           ) do
      redirect(conn, external: checkout_url)
    else
      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, :not_configured} ->
        conn
        |> put_flash(:error, "Advertising billing is not enabled for this release.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :invalid_amount} ->
        conn
        |> put_flash(:error, "Choose a top-up between $5 and $500.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Stripe could not start checkout. Please try again.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
    end
  end

  def top_up(conn, %{"slug" => slug}) do
    conn
    |> put_flash(:error, "Choose an advertising credit amount.")
    |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
  end

  def create(conn, %{"slug" => slug, "campaign" => %{"target" => target}}) do
    case parse_target(target) do
      {:ok, type, id} ->
        create_campaign(conn, slug, type, id)

      :error ->
        conn
        |> put_flash(:error, "Choose an eligible sandbox, job, or update.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
    end
  end

  def create(conn, %{"slug" => slug}) do
    conn
    |> put_flash(:error, "Choose an item to promote.")
    |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
  end

  def pause(conn, %{"slug" => slug, "id" => id}) do
    case Promotions.pause(slug, conn.assigns.viewer, id) do
      :ok ->
        conn
        |> put_flash(:info, "Promotion paused.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        not_found(conn)
    end
  end

  defp create_campaign(conn, slug, type, id) do
    case Promotions.create(slug, conn.assigns.viewer, type, id) do
      {:ok, _id} ->
        conn
        |> put_flash(:info, "Promotion saved.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :not_available} ->
        conn
        |> put_flash(:error, "Promotion is not available in this release phase.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :already_promoted} ->
        conn
        |> put_flash(:error, "That item already has a promotion.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")

      {:error, :forbidden} ->
        forbidden(conn)

      {:error, :not_found} ->
        not_found(conn)

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Choose an eligible sandbox, job, or update.")
        |> redirect(to: ~p"/sandboxes/#{slug}/advertising")
    end
  end

  defp parse_target(value) when is_binary(value) do
    case String.split(value, ":", parts: 2) do
      [type, id] when type in ["sandbox", "job", "update"] -> {:ok, type, id}
      _other -> :error
    end
  end

  defp parse_target(_value), do: :error

  defp positive_amount(value) when is_binary(value) do
    case Integer.parse(value) do
      {amount, ""} when amount >= 500 and amount <= 50_000 -> {:ok, amount}
      _other -> {:error, :invalid_amount}
    end
  end

  defp positive_amount(_value), do: {:error, :invalid_amount}

  defp maybe_checkout_flash(conn, %{"checkout" => "success"}),
    do:
      put_flash(
        conn,
        :info,
        "Payment is processing. Your credits appear after Stripe confirms it."
      )

  defp maybe_checkout_flash(conn, %{"checkout" => "cancelled"}),
    do: put_flash(conn, :info, "Checkout was cancelled; no payment was taken.")

  defp maybe_checkout_flash(conn, _params), do: conn
end
