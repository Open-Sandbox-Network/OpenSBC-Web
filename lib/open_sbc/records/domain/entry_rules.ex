defmodule OpenSbc.Records.Domain.EntryRules do
  @moduledoc false

  alias OpenSbc.Input.Domain.Text

  @title_limit 120
  @body_limit 10_000
  @owner_kinds [:statement, :event, :correction, :shutdown, :reopened]

  @type input :: %{
          kind: atom() | nil,
          title: String.t(),
          body: String.t() | nil,
          occurred_on: Date.t() | nil,
          corrects_sequence: pos_integer() | nil
        }

  @type context :: %{last_sequence: pos_integer() | nil, shut_down: boolean()}

  @spec writable_kinds() :: [atom()]
  def writable_kinds, do: @owner_kinds

  @spec state_error(atom() | nil, boolean()) :: String.t() | nil
  def state_error(:shutdown, true), do: "This sandbox is already marked as shut down."
  def state_error(:reopened, false), do: "Only a shut-down sandbox can be reopened."
  def state_error(_kind, _shut_down), do: nil

  @spec validate(map(), context(), Date.t()) ::
          {:ok, input()} | {:error, {:invalid, [{atom(), String.t()}]}}
  def validate(params, context, %Date{} = today) do
    kind = Enum.find(@owner_kinds, &(Atom.to_string(&1) == params["kind"]))
    title = Text.line(params["title"])
    raw_body = Text.text(params["body"])
    {occurred_on, date_error} = occurred_on(params["occurred_on"], today)
    {corrects, corrects_error} = corrects(kind, params["corrects"], context.last_sequence)

    errors =
      [
        kind:
          if(is_nil(kind),
            do: "Choose what kind of record this is.",
            else: state_error(kind, context.shut_down)
          ),
        title: title_error(title),
        body: if(Text.too_long?(raw_body, @body_limit), do: Text.too_long_message(@body_limit)),
        occurred_on: date_error,
        corrects: corrects_error
      ]
      |> Enum.reject(fn {_field, message} -> is_nil(message) end)

    if errors == [],
      do:
        {:ok,
         %{
           kind: kind,
           title: title,
           body: Text.blank_to_nil(raw_body),
           occurred_on: occurred_on,
           corrects_sequence: corrects
         }},
      else: {:error, {:invalid, errors}}
  end

  defp title_error(""), do: "Give the record a title."

  defp title_error(title),
    do: if(Text.too_long?(title, @title_limit), do: Text.too_long_message(@title_limit))

  defp occurred_on(value, _today) when value in [nil, ""], do: {nil, nil}

  defp occurred_on(value, today) when is_binary(value) do
    case Date.from_iso8601(value) do
      {:ok, date} ->
        if Date.compare(date, today) == :gt,
          do: {nil, "The date cannot be in the future."},
          else: {date, nil}

      {:error, _reason} ->
        {nil, "Enter a valid date."}
    end
  end

  defp occurred_on(_value, _today), do: {nil, "Enter a valid date."}

  defp corrects(:correction, value, last_sequence) do
    case value && Integer.parse(to_string(value)) do
      {sequence, ""}
      when is_integer(last_sequence) and sequence >= 1 and sequence <= last_sequence ->
        {sequence, nil}

      _invalid ->
        {nil, "Choose the record number you are correcting."}
    end
  end

  defp corrects(_kind, _value, _last_sequence), do: {nil, nil}
end
