# frozen_string_literal: true

class SheetService
  COLUMN_DEFS = [
    { key: :primary, type: "TEXT_NUMBER", width: 260, primary: true },
    { key: :level, type: "TEXT_NUMBER", width: 100 },
    { key: :company, type: "TEXT_NUMBER", width: 220 },
    { key: :sector, type: "TEXT_NUMBER", width: 160 },
    { key: :arr, type: "TEXT_NUMBER", width: 120 },
    { key: :country, type: "TEXT_NUMBER", width: 150 },
    { key: :state, type: "TEXT_NUMBER", width: 90 },
    { key: :city, type: "TEXT_NUMBER", width: 160 },
    { key: :postal_code, type: "TEXT_NUMBER", width: 100 },
    { key: :address, type: "TEXT_NUMBER", width: 240 }
  ].freeze

  def initialize(client:, config:)
    @client = client
    @config = config
    @column_titles = config.columns
    @batch_size = config.batch_size
  end

  def resolve_sheet_id
    return ENV["SMARTSHEET_SHEET_ID"] unless blank?(ENV["SMARTSHEET_SHEET_ID"])
    raise "SMARTSHEET_SHEET_ID is required when create_sheet_if_missing is false" unless @config.create_sheet_if_missing?

    response = @client.post("/sheets", { name: @config.sheet_name, columns: build_sheet_columns })
    sheet_id = response.fetch("result").fetch("id")
    puts "Created sheet #{sheet_id}."
    sheet_id.to_s
  end

  def fetch_column_map(sheet_id)
    sheet = @client.get("/sheets/#{sheet_id}")
    column_map = sheet.fetch("columns").each_with_object({}) do |column, memo|
      memo[column.fetch("title")] = column.fetch("id")
    end
    validate_columns!(column_map)
    column_map
  end

  def clear_sheet(sheet_id)
    sheet = @client.get("/sheets/#{sheet_id}")
    row_ids = sheet.fetch("rows", []).map { |row| row.fetch("id") }
    return if row_ids.empty?

    row_ids.each_slice(@batch_size) do |slice|
      @client.delete("/sheets/#{sheet_id}/rows?ids=#{slice.join(',')}&ignoreRowsNotFound=true")
    end

    puts "Deleted #{row_ids.size} existing rows."
  end

  def add_top_level_row(sheet_id, row)
    add_top_level_rows(sheet_id, [row]).first
  end

  def add_child_row(sheet_id, parent_id, row)
    add_child_rows(sheet_id, parent_id, [row]).first
  end

  def add_top_level_rows(sheet_id, rows)
    create_rows(sheet_id, rows.map { |row| row.merge(toBottom: true) })
  end

  def add_child_rows(sheet_id, parent_id, rows)
    create_rows(sheet_id, rows.map { |row| row.merge(parentId: parent_id, toBottom: true) })
  end

  def set_total_formula(sheet_id, row_id, formula_cell)
    @client.put(
      "/sheets/#{sheet_id}/rows",
      [
        {
          id: row_id,
          cells: [formula_cell]
        }
      ]
    )
  end

  private

  def build_sheet_columns
    COLUMN_DEFS.map do |definition|
      title = @column_titles.fetch(definition.fetch(:key).to_s)
      {
        title: title,
        type: definition.fetch(:type),
        width: definition.fetch(:width),
        primary: definition[:primary]
      }.compact
    end
  end

  def create_rows(sheet_id, rows)
    response = @client.post("/sheets/#{sheet_id}/rows", rows)
    Array(response.fetch("result")).map { |row| row.fetch("id") }
  end

  def validate_columns!(column_map)
    required_titles = @column_titles.values
    missing = required_titles.reject { |title| column_map.key?(title) }
    return if missing.empty?

    raise "The target sheet is missing required columns: #{missing.join(', ')}"
  end

  def blank?(value)
    value.nil? || value.to_s.strip.empty?
  end
end
