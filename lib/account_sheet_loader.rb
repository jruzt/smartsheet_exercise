# frozen_string_literal: true

require "pathname"

require_relative "account_csv_reader"
require_relative "app_config"
require_relative "env_loader"
require_relative "legacy_row_loader"
require_relative "optimized_row_loader"
require_relative "row_factory"
require_relative "sheet_service"
require_relative "smartsheet_client"

class AccountSheetLoader
  ROOT = Pathname.new(__dir__).parent

  def initialize
    EnvLoader.load!(ROOT.join(".env"))
    @config = AppConfig.new(root: ROOT)
    @client = SmartsheetClient.new(
      base_url: @config.base_url,
      token: ENV.fetch("SMARTSHEET_ACCESS_TOKEN"),
      integration_source: @config.integration_source
    )
    @sheet_service = SheetService.new(client: @client, config: @config)
    @row_factory = RowFactory.new(column_titles: @config.columns)
  end

  def run!
    rows = AccountCsvReader.new(path: @config.csv_path).read
    puts "CSV rows loaded: #{rows.size}"
    sheet_id = @sheet_service.resolve_sheet_id
    column_map = @sheet_service.fetch_column_map(sheet_id)
    @sheet_service.clear_sheet(sheet_id) if @config.clean_sheet_before_load?
    counters = row_loader.load(sheet_id: sheet_id, column_map: column_map, rows: rows)
    print_counters(counters)
    puts "Load complete for sheet #{sheet_id}."
  end

  private

  def row_loader
    loader_class = @config.optimized_row_batches? ? OptimizedRowLoader : LegacyRowLoader
    loader_class.new(
      sheet_service: @sheet_service,
      row_factory: @row_factory,
      grouping_levels: @config.grouping_levels,
      batch_size: @config.batch_size
    )
  end

  def print_counters(counters)
    @config.grouping_levels.each do |level|
      puts "#{level.capitalize} rows loaded: #{counters[level]}"
    end
    puts "Accounts loaded: #{counters['account']}"
  end
end
