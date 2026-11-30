--------------------------------------------------------------------------------
-- spi_slave.vhd
-- Ведений (Slave) пристрій SPI: приймач слова з лінії MOSI та передавач у MISO.
-- Лабораторна робота №3, варіант 15 (SPI, VHDL). Оліферчук Р. М., КІ-408.
--
-- Лінії SCK, SS_n і MOSI асинхронні відносно clk, тому кожна проходить через
-- дворівневий синхронізатор (захист від метастабільності). Фронти SCK
-- виявляються порівнянням двох послідовних синхронізованих значень, отже
-- f_clk має бути щонайменше в 8 разів вищою за f_SCK (CLK_DIV >= 4 у master).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity spi_slave is
  generic (
    DATA_W : positive := 8;
    CPOL   : std_logic := '0';
    CPHA   : std_logic := '0'
  );
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    tx_data  : in  std_logic_vector(DATA_W-1 downto 0);  -- слово для відповіді (MISO)
    rx_data  : out std_logic_vector(DATA_W-1 downto 0);  -- прийняте слово (MOSI)
    rx_valid : out std_logic;                            -- імпульс: слово прийнято
    sclk     : in  std_logic;
    ss_n     : in  std_logic;
    mosi     : in  std_logic;
    miso     : out std_logic
  );
end entity;

architecture rtl of spi_slave is
  -- синхронізатори: [0] - перший тригер, [1] - другий, [2] - попереднє значення
  signal sck_s  : std_logic_vector(2 downto 0) := (others => CPOL);
  signal ss_s   : std_logic_vector(2 downto 0) := (others => '1');
  signal mosi_s : std_logic_vector(1 downto 0) := (others => '0');

  signal tx_sreg : std_logic_vector(DATA_W-1 downto 0) := (others => '0');
  signal rx_sreg : std_logic_vector(DATA_W-1 downto 0) := (others => '0');
  signal rx_out  : std_logic_vector(DATA_W-1 downto 0) := (others => '0');
  signal bit_cnt : natural range 0 to DATA_W-1 := 0;
  signal first   : std_logic := '1';     -- ще не було переднього фронту в слові
  signal valid_r : std_logic := '0';
begin

  process (clk)
    variable edge, lead, samp : boolean;
  begin
    if rising_edge(clk) then
      sck_s  <= sck_s(1 downto 0) & sclk;
      ss_s   <= ss_s(1 downto 0) & ss_n;
      mosi_s <= mosi_s(0) & mosi;
      valid_r <= '0';

      if rst = '1' then
        bit_cnt <= 0;
        first   <= '1';
        rx_sreg <= (others => '0');
      elsif ss_s(1) = '1' then
        -- ведений не вибраний: готуємо слово для наступної транзакції
        tx_sreg <= tx_data;
        bit_cnt <= 0;
        first   <= '1';
      else
        edge := sck_s(1) /= sck_s(2);
        lead := sck_s(2) = CPOL;                 -- перехід зі стану спокою
        samp := (lead and CPHA = '0') or ((not lead) and CPHA = '1');
        if edge then
          if lead then
            first <= '0';
          end if;
          if samp then
            rx_sreg <= rx_sreg(DATA_W-2 downto 0) & mosi_s(1);
            if bit_cnt = DATA_W-1 then
              bit_cnt <= 0;
              rx_out  <= rx_sreg(DATA_W-2 downto 0) & mosi_s(1);
              valid_r <= '1';
            else
              bit_cnt <= bit_cnt + 1;
            end if;
          elsif not (CPHA = '1' and first = '1') then
            tx_sreg <= tx_sreg(DATA_W-2 downto 0) & '0';   -- наступний біт на MISO
          end if;
        end if;
      end if;
    end if;
  end process;

  miso     <= tx_sreg(DATA_W-1);
  rx_data  <= rx_out;
  rx_valid <= valid_r;

end architecture;
