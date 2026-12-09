--------------------------------------------------------------------------------
-- spi_master.vhd
-- Ведучий (Master) пристрій інтерфейсу SPI.
-- Лабораторна робота №3, варіант 15 (SPI, VHDL). Оліферчук Р. М., КІ-408.
--
-- Модуль генерує тактовий сигнал SCK, сигнал вибору веденого SS_n і за одну
-- транзакцію одночасно передає байт tx_data лінією MOSI (передавач, Tx) та
-- приймає байт лінією MISO у rx_data (приймач, Rx) — SPI є повнодуплексним.
--
-- Режим задається генериками CPOL/CPHA (режими 0..3):
--   CPOL - рівень SCK у стані спокою;
--   CPHA = 0 - дані фіксуються (sample) на передньому фронті, змінюються на задньому;
--   CPHA = 1 - дані змінюються на передньому фронті, фіксуються на задньому.
-- Частота SCK = f_clk / (2 * CLK_DIV). Передача - старшим бітом уперед (MSB first).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_master is
  generic (
    DATA_W  : positive := 8;      -- розрядність слова
    CLK_DIV : positive := 4;      -- тактів clk на половину періоду SCK
    CPOL    : std_logic := '0';   -- полярність SCK
    CPHA    : std_logic := '0'    -- фаза SCK
  );
  port (
    clk     : in  std_logic;                            -- системний такт
    rst     : in  std_logic;                            -- синхронне скидання, активний '1'
    -- користувацький інтерфейс
    start   : in  std_logic;                            -- запуск транзакції (імпульс)
    tx_data : in  std_logic_vector(DATA_W-1 downto 0);  -- байт для передачі
    rx_data : out std_logic_vector(DATA_W-1 downto 0);  -- прийнятий байт
    busy    : out std_logic;                            -- '1' під час транзакції
    done    : out std_logic;                            -- імпульс на 1 такт після транзакції
    -- лінії SPI
    sclk    : out std_logic;
    mosi    : out std_logic;
    miso    : in  std_logic;
    ss_n    : out std_logic
  );
end entity;

architecture rtl of spi_master is
  -- Стани скінченного автомата
  --   IDLE  - очікування start, SS_n = '1', SCK = CPOL;
  --   SETUP - SS_n = '0', витримка CLK_DIV тактів до першого фронту SCK;
  --   XFER  - 2*DATA_W фронтів SCK, зсув MOSI / фіксація MISO;
  --   HOLD  - витримка CLK_DIV тактів після останнього фронту;
  --   FIN   - зняття SS_n, видача rx_data та імпульсу done.
  type state_t is (IDLE, SETUP, XFER, HOLD, FIN);
  signal state    : state_t := IDLE;

  signal div_cnt  : natural range 0 to CLK_DIV-1 := 0;      -- дільник частоти
  signal edge_cnt : natural range 0 to 2*DATA_W-1 := 0;     -- номер фронту SCK
  signal sclk_r   : std_logic := CPOL;
  signal ss_r     : std_logic := '1';
  signal tx_sreg  : std_logic_vector(DATA_W-1 downto 0) := (others => '0');  -- зсувний регістр Tx
  signal rx_sreg  : std_logic_vector(DATA_W-1 downto 0) := (others => '0');  -- зсувний регістр Rx
  signal rx_out   : std_logic_vector(DATA_W-1 downto 0) := (others => '0');
  signal done_r   : std_logic := '0';
begin

  process (clk)
    variable lead : boolean;   -- поточний фронт є переднім (непарний за рахунком)
    variable samp : boolean;   -- на цьому фронті фіксується MISO
  begin
    if rising_edge(clk) then
      done_r <= '0';
      if rst = '1' then
        state    <= IDLE;
        div_cnt  <= 0;
        edge_cnt <= 0;
        sclk_r   <= CPOL;
        ss_r     <= '1';
        rx_sreg  <= (others => '0');
      else
        case state is
          when IDLE =>
            sclk_r <= CPOL;
            ss_r   <= '1';
            if start = '1' then
              tx_sreg  <= tx_data;          -- MSB одразу на лінії MOSI
              ss_r     <= '0';
              div_cnt  <= 0;
              edge_cnt <= 0;
              state    <= SETUP;
            end if;

          when SETUP =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              state   <= XFER;
            else
              div_cnt <= div_cnt + 1;
            end if;

          when XFER =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              sclk_r  <= not sclk_r;                  -- черговий фронт SCK
              lead := (edge_cnt mod 2 = 0);
              samp := (lead and CPHA = '0') or (not lead and CPHA = '1');
              if samp then
                rx_sreg <= rx_sreg(DATA_W-2 downto 0) & miso;       -- приймач
              elsif edge_cnt /= 0 then
                tx_sreg <= tx_sreg(DATA_W-2 downto 0) & '0';        -- передавач
              end if;
              if edge_cnt = 2*DATA_W-1 then
                state <= HOLD;
              else
                edge_cnt <= edge_cnt + 1;
              end if;
            else
              div_cnt <= div_cnt + 1;
            end if;

          when HOLD =>
            if div_cnt = CLK_DIV-1 then
              div_cnt <= 0;
              state   <= FIN;
            else
              div_cnt <= div_cnt + 1;
            end if;

          when FIN =>
            ss_r   <= '1';
            rx_out <= rx_sreg;
            done_r <= '1';
            state  <= IDLE;
        end case;
      end if;
    end if;
  end process;

  sclk    <= sclk_r;
  ss_n    <= ss_r;
  mosi    <= tx_sreg(DATA_W-1);
  rx_data <= rx_out;
  done    <= done_r;
  busy    <= '0' when state = IDLE else '1';

end architecture;
