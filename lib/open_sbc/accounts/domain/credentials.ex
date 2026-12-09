defmodule OpenSbc.Accounts.Domain.Credentials do
  @moduledoc false

  @email_max_length 190
  @identifier_max_length 190
  @password_min_length 10
  @password_max_length 128
  @password_max_bytes 1024

  @spec username(term()) :: String.t()
  def username(value) when is_binary(value), do: String.trim(value)
  def username(_value), do: ""

  @spec email(term()) :: String.t()
  def email(value) when is_binary(value), do: value |> String.trim() |> String.downcase()
  def email(_value), do: ""

  @spec identifier(term()) :: String.t()
  def identifier(value) when is_binary(value), do: String.trim(value)
  def identifier(_value), do: ""

  @spec password(term()) :: String.t()
  def password(value) when is_binary(value), do: value
  def password(_value), do: ""

  @spec username_problem(String.t()) :: String.t() | nil
  def username_problem(username) do
    if Regex.match?(~r/\A[A-Za-z0-9_-]{3,32}\z/, username),
      do: nil,
      else: "Use 3 to 32 letters, numbers, underscores or hyphens."
  end

  @spec email_problem(String.t()) :: String.t() | nil
  def email_problem(""), do: "Enter your email address."

  def email_problem(email) do
    cond do
      String.length(email) > @email_max_length ->
        "Use an address of #{@email_max_length} characters or fewer."

      not Regex.match?(~r/\A[^\s@]+@[^\s@]+\.[^\s@]{2,}\z/u, email) ->
        "Enter a full email address, such as name@example.com."

      true ->
        nil
    end
  end

  @spec password_problem(String.t()) :: String.t() | nil
  def password_problem(password) do
    length = String.length(password)

    if byte_size(password) <= @password_max_bytes and length >= @password_min_length and
         length <= @password_max_length,
       do: nil,
       else: "Use #{@password_min_length} to #{@password_max_length} characters."
  end

  @spec usable_identifier?(String.t()) :: boolean()
  def usable_identifier?(identifier) do
    identifier != "" and String.length(identifier) <= @identifier_max_length
  end

  @spec usable_password?(String.t()) :: boolean()
  def usable_password?(password),
    do: password != "" and byte_size(password) <= @password_max_bytes

  @spec email_identifier?(String.t()) :: boolean()
  def email_identifier?(identifier), do: String.contains?(identifier, "@")

  @spec rate_limit_key(String.t()) :: String.t()
  def rate_limit_key(identifier),
    do: identifier |> String.downcase() |> String.slice(0, @identifier_max_length)
end
