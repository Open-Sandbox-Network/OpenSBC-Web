defmodule OpenSbc.Policies.Domain.PolicyKind do
  @moduledoc false

  @kinds [:terms, :privacy]

  @link_text %{
    terms:
      ~r/\b(terms|conditions|terms of (service|use)|tos|eula|user agreement|community guidelines)\b/iu,
    privacy: ~r/\bprivacy\b/iu
  }

  @link_href %{
    terms: ~r/(terms|tos|conditions|eula|user-agreement)/i,
    privacy: ~r/privacy/i
  }

  @content %{
    terms: ~r/\b(terms|agree|agreement|conditions)\b/iu,
    privacy: ~r/\b(privacy|personal (data|information))\b/iu
  }

  @paths %{
    terms:
      ~w(/terms /tos /terms-of-service /terms-of-use /terms-and-conditions /legal/terms /legal/tos /legal/terms-of-service /legal/terms-of-use /info/terms /policies/terms /legal),
    privacy:
      ~w(/privacy /privacy-policy /legal/privacy /legal/privacy-policy /legal/privacy-notice /privacy-notice /info/privacy /policies/privacy)
  }

  @type t :: :terms | :privacy

  @spec all() :: [t()]
  def all, do: @kinds

  @spec from_param(term()) :: t() | nil
  def from_param("terms"), do: :terms
  def from_param("privacy"), do: :privacy
  def from_param(_param), do: nil

  @spec label(t()) :: String.t()
  def label(:terms), do: "Terms of service"
  def label(:privacy), do: "Privacy policy"

  @spec link_score(t(), String.t(), String.t()) :: non_neg_integer()
  def link_score(kind, text, href) do
    text_score = if Regex.match?(@link_text[kind], text), do: 2, else: 0
    href_score = if Regex.match?(@link_href[kind], href), do: 1, else: 0
    text_score + href_score
  end

  @spec guessed_paths(t()) :: [String.t()]
  def guessed_paths(kind), do: Map.fetch!(@paths, kind)

  @minimum_characters 500

  @spec looks_like?(t(), String.t()) :: boolean()
  def looks_like?(kind, text),
    do: String.length(text) >= @minimum_characters and Regex.match?(@content[kind], text)
end
