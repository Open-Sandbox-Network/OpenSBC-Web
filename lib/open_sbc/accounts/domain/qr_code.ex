defmodule OpenSbc.Accounts.Domain.QrCode do
  @moduledoc false

  import Bitwise

  @max_version 10

  @block_layouts %{
    1 => {10, [{1, 16}]},
    2 => {16, [{1, 28}]},
    3 => {26, [{1, 44}]},
    4 => {18, [{2, 32}]},
    5 => {24, [{2, 43}]},
    6 => {16, [{4, 27}]},
    7 => {18, [{4, 31}]},
    8 => {22, [{2, 38}, {2, 39}]},
    9 => {22, [{3, 36}, {2, 37}]},
    10 => {26, [{4, 43}, {1, 44}]}
  }

  @alignment_centres %{
    1 => [],
    2 => [6, 18],
    3 => [6, 22],
    4 => [6, 26],
    5 => [6, 30],
    6 => [6, 34],
    7 => [6, 22, 38],
    8 => [6, 24, 42],
    9 => [6, 26, 46],
    10 => [6, 28, 50]
  }

  @exponents List.to_tuple([
               1
               | Enum.scan(1..254, 1, fn _index, previous ->
                   doubled = previous <<< 1
                   if doubled > 255, do: bxor(doubled, 0x11D), else: doubled
                 end)
             ])

  @logarithms @exponents |> Tuple.to_list() |> Enum.with_index() |> Map.new()

  @finder_like_runs [
    [true, false, true, true, true, false, true, false, false, false, false],
    [false, false, false, false, true, false, true, true, true, false, true]
  ]

  @spec encode(String.t()) :: {:ok, [[boolean()]]} | {:error, :too_long}
  def encode(text) when is_binary(text) do
    case Enum.find(1..@max_version, &(byte_capacity(&1) >= byte_size(text))) do
      nil -> {:error, :too_long}
      version -> {:ok, build(text, version)}
    end
  end

  defp build(text, version) do
    size = version * 4 + 17
    reserved = function_modules(version, size)
    padded_bits = Stream.concat(codeword_bits(text, version), Stream.cycle([false]))
    data_modules = Enum.zip(data_positions(size, reserved), padded_bits)

    0..7
    |> Enum.map(&render(reserved, data_modules, &1, size))
    |> Enum.min_by(&penalty/1)
  end

  defp byte_capacity(version) do
    div(data_codeword_count(version) * 8 - 4 - count_bits(version), 8)
  end

  defp count_bits(version) when version < 10, do: 8
  defp count_bits(_version), do: 16

  defp data_codeword_count(version) do
    {_correction_count, groups} = Map.fetch!(@block_layouts, version)
    Enum.reduce(groups, 0, fn {blocks, block_size}, total -> total + blocks * block_size end)
  end

  defp codeword_bits(text, version) do
    {correction_count, groups} = Map.fetch!(@block_layouts, version)
    blocks = text |> data_codewords(version) |> split_blocks(groups)
    [_leading | coefficients] = generator(correction_count)
    corrections = Enum.map(blocks, &error_correction(&1, coefficients))
    codewords = interleave(blocks) ++ interleave(corrections)

    for byte <- codewords, shift <- 7..0//-1, do: band(byte >>> shift, 1) == 1
  end

  defp data_codewords(text, version) do
    capacity_bits = data_codeword_count(version) * 8
    count_width = count_bits(version)
    message = <<4::4, byte_size(text)::size(count_width), text::binary>>
    terminator = min(4, capacity_bits - bit_size(message))
    message = <<message::bitstring, 0::size(terminator)>>
    alignment = rem(8 - rem(bit_size(message), 8), 8)
    bytes = :binary.bin_to_list(<<message::bitstring, 0::size(alignment)>>)
    padding = Enum.take(Stream.cycle([0xEC, 0x11]), data_codeword_count(version) - length(bytes))
    bytes ++ padding
  end

  defp split_blocks(codewords, groups) do
    sizes =
      Enum.flat_map(groups, fn {blocks, block_size} -> List.duplicate(block_size, blocks) end)

    {blocks, []} = Enum.map_reduce(sizes, codewords, &Enum.split(&2, &1))
    blocks
  end

  defp interleave(blocks) do
    longest = blocks |> Enum.map(&length/1) |> Enum.max()

    for index <- 0..(longest - 1),
        block <- blocks,
        index < length(block),
        do: Enum.at(block, index)
  end

  defp generator(degree) do
    Enum.reduce(0..(degree - 1), [1], fn power, polynomial ->
      shifted = polynomial ++ [0]
      scaled = [0 | Enum.map(polynomial, &multiply(&1, elem(@exponents, power)))]
      Enum.zip_with(shifted, scaled, &bxor/2)
    end)
  end

  defp error_correction(data, coefficients) do
    Enum.reduce(data, List.duplicate(0, length(coefficients)), fn byte, [first | rest] ->
      factor = bxor(byte, first)

      Enum.zip_with(rest ++ [0], coefficients, fn value, coefficient ->
        bxor(value, multiply(coefficient, factor))
      end)
    end)
  end

  defp multiply(0, _right), do: 0
  defp multiply(_left, 0), do: 0

  defp multiply(left, right) do
    exponent = Map.fetch!(@logarithms, left) + Map.fetch!(@logarithms, right)
    elem(@exponents, rem(exponent, 255))
  end

  defp function_modules(version, size) do
    %{}
    |> put_timing(size)
    |> put_finders(size)
    |> put_alignments(version)
    |> Map.merge(format_modules(0, size))
    |> put_version(version, size)
  end

  defp put_timing(modules, size) do
    Enum.reduce(0..(size - 1), modules, fn index, acc ->
      dark = rem(index, 2) == 0
      acc |> Map.put({6, index}, dark) |> Map.put({index, 6}, dark)
    end)
  end

  defp put_finders(modules, size) do
    Enum.reduce([{0, 0}, {0, size - 7}, {size - 7, 0}], modules, fn {top, left}, acc ->
      for row <- -1..7,
          column <- -1..7,
          (top + row) in 0..(size - 1),
          (left + column) in 0..(size - 1),
          reduce: acc do
        acc -> Map.put(acc, {top + row, left + column}, finder_dark?(row, column))
      end
    end)
  end

  defp finder_dark?(row, column) do
    distance = max(abs(row - 3), abs(column - 3))
    distance != 2 and distance != 4
  end

  defp put_alignments(modules, version) do
    centres = Map.fetch!(@alignment_centres, version)
    last = length(centres) - 1

    for {row, row_index} <- Enum.with_index(centres),
        {column, column_index} <- Enum.with_index(centres),
        not finder_corner?(row_index, column_index, last),
        row_offset <- -2..2,
        column_offset <- -2..2,
        reduce: modules do
      acc ->
        dark = max(abs(row_offset), abs(column_offset)) != 1
        Map.put(acc, {row + row_offset, column + column_offset}, dark)
    end
  end

  defp finder_corner?(0, 0, _last), do: true
  defp finder_corner?(0, last, last), do: true
  defp finder_corner?(last, 0, last), do: true
  defp finder_corner?(_row_index, _column_index, _last), do: false

  defp format_modules(mask, size) do
    bits = format_bits(mask)
    bit = fn index -> band(bits >>> index, 1) == 1 end

    first_copy =
      Enum.map(0..5, &{{&1, 8}, bit.(&1)}) ++
        [{{7, 8}, bit.(6)}, {{8, 8}, bit.(7)}, {{8, 7}, bit.(8)}] ++
        Enum.map(9..14, &{{8, 14 - &1}, bit.(&1)})

    second_copy =
      Enum.map(0..7, &{{8, size - 1 - &1}, bit.(&1)}) ++
        Enum.map(8..14, &{{size - 15 + &1, 8}, bit.(&1)})

    Map.new([{{size - 8, 8}, true} | first_copy ++ second_copy])
  end

  defp format_bits(mask) do
    remainder =
      Enum.reduce(1..10, mask, fn _round, value -> bxor(value <<< 1, (value >>> 9) * 0x537) end)

    bxor(mask <<< 10 ||| remainder, 0x5412)
  end

  defp put_version(modules, version, _size) when version < 7, do: modules

  defp put_version(modules, version, size) do
    remainder =
      Enum.reduce(1..12, version, fn _round, value ->
        bxor(value <<< 1, (value >>> 11) * 0x1F25)
      end)

    bits = version <<< 12 ||| remainder

    Enum.reduce(0..17, modules, fn index, acc ->
      dark = band(bits >>> index, 1) == 1
      near_edge = size - 11 + rem(index, 3)
      along = div(index, 3)
      acc |> Map.put({along, near_edge}, dark) |> Map.put({near_edge, along}, dark)
    end)
  end

  defp data_positions(size, reserved) do
    for right <- (size - 1)..2//-2,
        pair_right <- [if(right <= 6, do: right - 1, else: right)],
        vertical <- 0..(size - 1),
        offset <- 0..1,
        column <- [pair_right - offset],
        row <- [if(upward?(pair_right), do: size - 1 - vertical, else: vertical)],
        not Map.has_key?(reserved, {row, column}),
        do: {row, column}
  end

  defp upward?(right), do: band(right + 1, 2) == 0

  defp render(reserved, data_modules, mask, size) do
    masked =
      Map.new(data_modules, fn {{row, column} = position, dark} ->
        {position, dark != masked?(mask, row, column)}
      end)

    modules = reserved |> Map.merge(format_modules(mask, size)) |> Map.merge(masked)

    for row <- 0..(size - 1) do
      for column <- 0..(size - 1), do: Map.get(modules, {row, column}, false)
    end
  end

  defp masked?(0, row, column), do: rem(row + column, 2) == 0
  defp masked?(1, row, _column), do: rem(row, 2) == 0
  defp masked?(2, _row, column), do: rem(column, 3) == 0
  defp masked?(3, row, column), do: rem(row + column, 3) == 0
  defp masked?(4, row, column), do: rem(div(row, 2) + div(column, 3), 2) == 0
  defp masked?(5, row, column), do: rem(row * column, 2) + rem(row * column, 3) == 0
  defp masked?(6, row, column), do: rem(rem(row * column, 2) + rem(row * column, 3), 2) == 0
  defp masked?(7, row, column), do: rem(rem(row + column, 2) + rem(row * column, 3), 2) == 0

  defp penalty(rows) do
    columns = rows |> Enum.zip() |> Enum.map(&Tuple.to_list/1)

    run_penalty(rows) + run_penalty(columns) + block_penalty(rows) + finder_penalty(rows) +
      finder_penalty(columns) + balance_penalty(rows)
  end

  defp run_penalty(lines) do
    for line <- lines, run <- Enum.chunk_by(line, & &1), length(run) >= 5, reduce: 0 do
      total -> total + 3 + length(run) - 5
    end
  end

  defp block_penalty(rows) do
    rows
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.reduce(0, fn [upper, lower], total ->
      squares = Enum.zip([upper, tl(upper), lower, tl(lower)])
      total + 3 * Enum.count(squares, fn {a, b, c, d} -> a == b and b == c and c == d end)
    end)
  end

  defp finder_penalty(lines) do
    for line <- lines,
        window <- Enum.chunk_every(line, 11, 1, :discard),
        window in @finder_like_runs,
        reduce: 0 do
      total -> total + 40
    end
  end

  defp balance_penalty(rows) do
    total = length(rows) * length(rows)
    dark = rows |> List.flatten() |> Enum.count(& &1)
    steps = div(abs(dark * 20 - total * 10) + total - 1, total) - 1
    max(steps, 0) * 10
  end
end
