require 'httparty'
require 'nokogiri'
require 'csv'
require 'yaml'
require 'logger'

class BookParser
  def initialize
    @config = YAML.load_file('config/application.yml')
    @logger = Logger.new(@config['log_file'])
    @logger.level = Logger::INFO
    console = Logger.new($stdout)
    @logger.extend(ActiveSupport::Logger.broadcast(console)) if defined?(ActiveSupport)
  end

  def run
    url = @config['url']
    @logger.info("Починаю парсинг сайту: #{url}")

    begin
      response = HTTParty.get(url)

      if response.code == 200
        @logger.info("Сайт успішно завантажено. Обробка даних...")
        books = parse_html(response.body)
        save_to_csv(books)
        @logger.info("Роботу завершено успішно!")
      else
        @logger.error("Помилка запиту: код #{response.code}")
      end

    rescue StandardError => e
      @logger.fatal("Критична помилка: #{e.message}")
    end
  end

  private

  def parse_html(html_body)
    doc = Nokogiri::HTML(html_body)
    data = []

    doc.css('.product_pod').each do |book|
      title = book.css('h3 a').first['title']
      price = book.css('.price_color').text
      
      availability = book.css('.instock.availability').text.strip

      data << [title, price, availability]
    end
    
    @logger.info("Знайдено #{data.size} елементів.")
    data
  end

  def save_to_csv(data)
    filepath = @config['output_file']
    
    CSV.open(filepath, 'w') do |csv|
      csv << ['Назва', 'Ціна', 'Наявність']
      data.each { |row| csv << row }
    end

    @logger.info("Дані збережено у файл: #{filepath}")
  end
end

bot = BookParser.new
bot.run