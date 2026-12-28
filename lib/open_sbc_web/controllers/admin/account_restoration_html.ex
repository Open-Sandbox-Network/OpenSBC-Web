defmodule OpenSbcWeb.Admin.AccountRestorationHTML do
  @moduledoc false

  use OpenSbcWeb, :html

  import OpenSbcWeb.AdminComponents

  embed_templates "account_restoration_html/*"

  def email_status(%{email: nil}), do: "This account has no email address."

  def email_status(%{email: email, email_confirmed: true}),
    do: "#{email} is confirmed on this account."

  def email_status(%{email: email}),
    do: "#{email} is not confirmed, so it cannot be used to reset the password."

  def sign_in_checks?(account), do: account.two_factor or account.passkey_count > 0

  def sign_in_checks_status(%{two_factor: true, passkey_count: 0}),
    do: "Two-factor authentication is on."

  def sign_in_checks_status(%{two_factor: true, passkey_count: count}),
    do: "Two-factor authentication is on, with #{count_noun(count, "passkey", "passkeys")}."

  def sign_in_checks_status(%{passkey_count: 0}),
    do: "Two-factor authentication is off and there are no passkeys."

  def sign_in_checks_status(%{passkey_count: count}),
    do: "Two-factor authentication is off, with #{count_noun(count, "passkey", "passkeys")}."
end
