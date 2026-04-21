# frozen_string_literal: true

class RowFactory
  def initialize(column_titles:)
    @column_titles = column_titles
  end

  def group_row(column_map:, level:, value:, path:, include_total_formula: false)
    {
      cells: [
        text_cell(column_map, "primary", value),
        text_cell(column_map, "level", level),
        formula_cell(column_map, "arr", "=SUM(CHILDREN())", include_total_formula),
        text_cell(column_map, "country", path["country"]),
        text_cell(column_map, "state", path["state"]),
        text_cell(column_map, "city", path["city"])
      ].compact
    }
  end

  def account_row(column_map:, account:)
    {
      cells: [
        text_cell(column_map, "primary", account[:company]),
        text_cell(column_map, "level", "account"),
        text_cell(column_map, "company", account[:company]),
        text_cell(column_map, "sector", account[:sector]),
        number_cell(column_map, "arr", account[:arr]),
        text_cell(column_map, "country", account[:country]),
        text_cell(column_map, "state", account[:state]),
        text_cell(column_map, "city", account[:city]),
        text_cell(column_map, "postal_code", account[:postal_code]),
        text_cell(column_map, "address", account[:address])
      ].compact
    }
  end

  def total_formula_cell(column_map:)
    {
      columnId: column_map.fetch(@column_titles.fetch("arr")),
      formula: "=SUM(CHILDREN())"
    }
  end

  private

  def text_cell(column_map, key, value)
    return if blank?(value)

    {
      columnId: column_map.fetch(@column_titles.fetch(key)),
      value: value,
      strict: false
    }
  end

  def number_cell(column_map, key, value)
    {
      columnId: column_map.fetch(@column_titles.fetch(key)),
      value: value
    }
  end

  def formula_cell(column_map, key, formula, enabled)
    return unless enabled

    {
      columnId: column_map.fetch(@column_titles.fetch(key)),
      formula: formula
    }
  end

  def blank?(value)
    value.nil? || value.to_s.strip.empty?
  end
end
