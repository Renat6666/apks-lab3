--------------------------------------------------------------------------------
-- spi_tb.vhd
-- Тестбенч для spi_master / spi_slave. Варіант 15 (SPI, VHDL). Оліферчук Р. М., КІ-408.
--
-- Тест 1 (режим 0, CPOL=0, CPHA=0): master <-> RTL slave, повний дуплекс,
--         чотири транзакції; перевіряються дані на обох сторонах.
-- Тест 2 (режим 3, CPOL=1, CPHA=1): другий master працює з поведінковою моделлю
--         зовнішнього веденого (процес ext_slave), яка видає біти на MISO і
--         незалежно від RTL фіксує біти MOSI на задньому (наростаючому) фронті SCK.
-- Тест 3: рівень SCK у стані спокою дорівнює CPOL, SS_n = '1' поза транзакцією.
-- Будь-яка невідповідність зупиняє симуляцію (severity failure).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_tb is
end entity;

architecture sim of spi_tb is
  constant T_CLK : time := 20 ns;                 -- 50 МГц
  type byte_arr is array (natural range <>) of std_logic_vector(7 downto 0);
  constant M_TX : byte_arr := (x"A5", x"3C", x"F0", x"15");   -- master -> slave
  constant S_TX : byte_arr := (x"5A", x"C3", x"0F", x"81");   -- slave  -> master

  signal clk, rst : std_logic := '1';
  signal sim_end  : boolean := false;

  -- тест 1: режим 0
  signal start0, busy0, done0, valid0 : std_logic := '0';
  signal m_tx0, m_rx0, s_tx0, s_rx0   : std_logic_vector(7 downto 0) := (others => '0');
  signal sclk0, mosi0, miso0, ss0     : std_logic;

  -- тест 2: режим 3 + поведінкова модель веденого
  signal start3, busy3, done3       : std_logic := '0';
  signal m_tx3, m_rx3               : std_logic_vector(7 downto 0) := (others => '0');
  signal sclk3, mosi3, ss3          : std_logic;
  signal miso3                      : std_logic := '0';
  signal ext_rx                     : std_logic_vector(7 downto 0) := (others => '0');
  constant EXT_TX : std_logic_vector(7 downto 0) := x"96";
begin
  clk <= not clk after T_CLK/2 when not sim_end else '0';

  -- DUT: master і slave у режимі 0
  u_m0 : entity work.spi_master generic map (8, 4, '0', '0')
    port map (clk, rst, start0, m_tx0, m_rx0, busy0, done0, sclk0, mosi0, miso0, ss0);
  u_s0 : entity work.spi_slave generic map (8, '0', '0')
    port map (clk, rst, s_tx0, s_rx0, valid0, sclk0, ss0, mosi0, miso0);

  -- DUT: master у режимі 3
  u_m3 : entity work.spi_master generic map (8, 4, '1', '1')
    port map (clk, rst, start3, m_tx3, m_rx3, busy3, done3, sclk3, mosi3, miso3, ss3);

  -- Поведінкова модель зовнішнього веденого для режиму 3:
  -- передній фронт (спадний) - виставити біт, задній (наростаючий) - зафіксувати MOSI.
  ext_slave : process
    variable sh : std_logic_vector(7 downto 0);
  begin
    wait until ss3 = '0';
    sh := EXT_TX;
    for i in 7 downto 0 loop
      wait until falling_edge(sclk3);
      miso3 <= sh(i);
      wait until rising_edge(sclk3);
      ext_rx(i) <= mosi3;
    end loop;
    wait until ss3 = '1';
  end process;

  stim : process
  begin
    rst <= '1';
    wait for 5*T_CLK;
    wait until rising_edge(clk);
    rst <= '0';
    wait for 4*T_CLK;

    -- Тест 3 (частина 1): стан спокою
    assert sclk0 = '0' and ss0 = '1' report "IDLE: SCK0/SS0 wrong" severity failure;
    assert sclk3 = '1' and ss3 = '1' report "IDLE: SCK3/SS3 wrong" severity failure;

    -- Тест 1: чотири повнодуплексні транзакції в режимі 0
    for k in M_TX'range loop
      m_tx0 <= M_TX(k);
      s_tx0 <= S_TX(k);
      wait until rising_edge(clk);
      wait until rising_edge(clk);
      start0 <= '1';
      wait until rising_edge(clk);
      start0 <= '0';
      wait until done0 = '1';
      wait until rising_edge(clk);
      assert m_rx0 = S_TX(k)
        report "TEST1: master received wrong byte" severity failure;
      assert s_rx0 = M_TX(k)
        report "TEST1: slave received wrong byte" severity failure;
      report "TEST1 transfer " & integer'image(k) & " OK: master got 0x" &
             to_hstring(m_rx0) & ", slave got 0x" & to_hstring(s_rx0);
      assert ss0 = '1' and sclk0 = '0' report "TEST3: idle after transfer" severity failure;
      wait for 10*T_CLK;
    end loop;

    -- Тест 2: режим 3 із зовнішньою моделлю веденого
    m_tx3 <= x"6E";
    wait until rising_edge(clk);
    start3 <= '1';
    wait until rising_edge(clk);
    start3 <= '0';
    wait until done3 = '1';
    wait until rising_edge(clk);
    assert m_rx3 = EXT_TX report "TEST2: master (mode 3) received wrong byte" severity failure;
    assert ext_rx = x"6E" report "TEST2: external slave received wrong byte" severity failure;
    report "TEST2 OK: master got 0x" & to_hstring(m_rx3) & ", external slave got 0x" & to_hstring(ext_rx);
    assert sclk3 = '1' and ss3 = '1' report "TEST3: mode 3 idle level" severity failure;

    wait for 20*T_CLK;
    report "ALL TESTS PASSED";
    sim_end <= true;
    wait;
  end process;

  -- Тест 3 (частина 2): SCK не змінюється, доки SS_n = '1'
  idle_mon : process (sclk0)
  begin
    if now > 0 ns and rst = '0' then
      assert ss0 = '0' report "TEST3: SCK toggled while SS_n = 1" severity failure;
    end if;
  end process;
end architecture;
