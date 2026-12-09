defmodule OpenSbcWeb.AccountComponents do
  @moduledoc false

  use OpenSbcWeb, :html

  alias OpenSbc.Accounts.Domain.{PasskeyChallenge, QrCode}
  alias OpenSbcWeb.ClientAddress

  @quiet_zone 4
  @passkey_challenge_key "passkey_challenge"

  def request_client(conn),
    do: %{ip: ClientAddress.ip(conn), user_agent: ClientAddress.user_agent(conn)}

  def relying_party, do: %{rp_id: OpenSbcWeb.Endpoint.host(), origin: OpenSbcWeb.Endpoint.url()}

  def safe_return_path(value) do
    with path when is_binary(path) <- OpenSbcWeb.ControllerHelpers.local_path(value, nil),
         false <- Regex.match?(~r/[\x00-\x1F\x7F\\]|%09/, path) do
      path
    else
      _unsafe -> nil
    end
  end

  def put_safe_return_path(conn) do
    return_to = conn |> Plug.Conn.get_session("return_to") |> safe_return_path()
    Plug.Conn.put_session(conn, "return_to", return_to)
  end

  def put_passkey_challenge(conn, challenge),
    do: Plug.Conn.put_session(conn, @passkey_challenge_key, PasskeyChallenge.to_map(challenge))

  def take_passkey_challenge(conn) do
    challenge =
      case PasskeyChallenge.from_map(Plug.Conn.get_session(conn, @passkey_challenge_key)) do
        {:ok, challenge} -> challenge
        :error -> nil
      end

    {challenge, Plug.Conn.delete_session(conn, @passkey_challenge_key)}
  end

  def json_error(conn, status, message) do
    conn
    |> Plug.Conn.put_status(status)
    |> Phoenix.Controller.json(%{error: message})
  end

  def form_params(params, key) do
    case params do
      %{^key => %{} = nested} -> nested
      _missing -> %{}
    end
  end

  def recovery_codes_left(0), do: "You have no recovery codes left."
  def recovery_codes_left(1), do: "You have 1 recovery code left."
  def recovery_codes_left(count), do: "You have #{count} recovery codes left."

  def settings_crumb(assigns) do
    ~H"""
    <li><a href={~p"/settings"}>Settings</a></li>
    """
  end

  def security_crumb(assigns) do
    ~H"""
    <li><a href={~p"/settings/security"}>Security</a></li>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  slot :inner_block, required: true

  def account_section(assigns) do
    ~H"""
    <section id={@id} class="accounts-section stack" aria-labelledby={@id <> "-title"}>
      <h2 id={@id <> "-title"}>{@title}</h2>
      {render_slot(@inner_block)}
    </section>
    """
  end

  attr :message, :string, default: nil

  def form_alert(assigns) do
    ~H"""
    <.notice :if={@message} tone="danger" icon="alert">
      <p role="alert">{@message}</p>
    </.notice>
    """
  end

  attr :return_to, :string, required: true

  def passkey_sign_in(assigns) do
    ~H"""
    <div class="accounts-passkey stack stack--tight" data-passkey-sign-in hidden>
      <.button type="button" block data-passkey-sign-in-button data-return-to={@return_to}>
        <.icon name="key" /> Sign in with a passkey
      </.button>
      <p class="field__error" data-passkey-message role="alert" hidden></p>
    </div>
    """
  end

  def passkey_registration(assigns) do
    ~H"""
    <div
      class="stack stack--tight"
      data-passkey-register
      data-return-to={~p"/settings/security" <> "#passkeys"}
      hidden
    >
      <div class="field">
        <label for="passkey-name" class="field__label">
          Name <span class="field__optional">(optional)</span>
        </label>
        <p id="passkey-name-hint" class="field__hint">
          Helps you tell your passkeys apart, such as Work laptop.
        </p>
        <input
          id="passkey-name"
          type="text"
          class="input"
          maxlength="64"
          autocomplete="off"
          aria-describedby="passkey-name-hint"
          data-passkey-name
        />
      </div>
      <div class="form__actions">
        <.button type="button" data-passkey-register-button>
          <.icon name="key" /> Add a passkey
        </.button>
      </div>
      <p class="field__error" data-passkey-message role="alert" hidden></p>
    </div>
    <p class="muted" data-passkey-unsupported>
      Adding a passkey needs a browser that supports passkeys, with JavaScript turned on.
    </p>
    """
  end

  attr :text, :string, required: true
  attr :label, :string, required: true

  def qr_code(assigns) do
    assigns = assign(assigns, :drawing, qr_drawing(assigns.text))

    ~H"""
    <svg
      :if={@drawing}
      class="accounts-qr"
      viewBox={"0 0 #{@drawing.extent} #{@drawing.extent}"}
      role="img"
      aria-label={@label}
      shape-rendering="crispEdges"
    >
      <rect width="100%" height="100%" fill="#ffffff" />
      <path d={@drawing.path} fill="#000000" />
    </svg>
    """
  end

  defp qr_drawing(text) do
    case QrCode.encode(text) do
      {:ok, rows} ->
        path =
          rows
          |> Enum.with_index()
          |> Enum.map_join(fn {row, y} -> row_path(row, y + @quiet_zone) end)

        %{extent: length(rows) + 2 * @quiet_zone, path: path}

      {:error, :too_long} ->
        nil
    end
  end

  defp row_path(row, y) do
    row
    |> Enum.with_index(@quiet_zone)
    |> Enum.chunk_by(fn {dark, _x} -> dark end)
    |> Enum.filter(fn [{dark, _x} | _rest] -> dark end)
    |> Enum.map_join(fn [{_dark, x} | _rest] = run ->
      "M#{x} #{y}h#{length(run)}v1h-#{length(run)}z"
    end)
  end
end
