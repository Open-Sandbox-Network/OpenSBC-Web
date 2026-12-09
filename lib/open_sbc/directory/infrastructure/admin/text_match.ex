defmodule OpenSbc.Directory.Infrastructure.Admin.TextMatch do
  @moduledoc false

  defmacro contains_text(field, term) do
    quote do
      fragment("instr(lower(coalesce(?, '')), lower(?)) > 0", unquote(field), unquote(term))
    end
  end
end
