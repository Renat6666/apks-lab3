--------------------------------------------------------------------------------
-- spi_top.vhd
-- Верхній рівень для синтезу: master і slave, з'єднані лініями SPI всередині ПЛІС,
-- лінії SPI додатково виведені на зовнішні виводи для спостереження.
-- Лабораторна робота №3, варіант 15 (SPI, VHDL). Оліферчук Р. М., КІ-408.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity spi_top is
  port (
    clk       : in  std_logic;
    rst       : in  std_logic;
    start     : in  std_logic;
    m_tx_data : in  std_logic_vector(7 downto 0);
    s_tx_data : in  std_logic_vector(7 downto 0);
    m_rx_data : out std_logic_vector(7 downto 0);
    s_rx_data : out std_logic_vector(7 downto 0);
    busy      : out std_logic;
    done      : out std_logic;
    s_valid   : out std_logic;
    sclk_o    : out std_logic;
    mosi_o    : out std_logic;
    miso_o    : out std_logic;
    ss_n_o    : out std_logic
  );
end entity;

architecture rtl of spi_top is
  signal sclk, mosi, miso, ss_n : std_logic;
begin
  u_master : entity work.spi_master
    generic map (DATA_W => 8, CLK_DIV => 4, CPOL => '0', CPHA => '0')
    port map (clk => clk, rst => rst, start => start, tx_data => m_tx_data,
              rx_data => m_rx_data, busy => busy, done => done,
              sclk => sclk, mosi => mosi, miso => miso, ss_n => ss_n);

  u_slave : entity work.spi_slave
    generic map (DATA_W => 8, CPOL => '0', CPHA => '0')
    port map (clk => clk, rst => rst, tx_data => s_tx_data, rx_data => s_rx_data,
              rx_valid => s_valid, sclk => sclk, ss_n => ss_n, mosi => mosi, miso => miso);

  sclk_o <= sclk;  mosi_o <= mosi;  miso_o <= miso;  ss_n_o <= ss_n;
end architecture;
