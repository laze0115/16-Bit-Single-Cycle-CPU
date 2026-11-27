library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity JMP is
    Port ( Address : in STD_LOGIC_VECTOR(11 DOWNTO 0);
           PC : in STD_LOGIC_VECTOR(15 DOWNTO 0);
           PC_Jump : out STD_LOGIC_VECTOR(15 DOWNTO 0));
end JMP;

architecture Behavioral of JMP is

begin

    PC_Jump <= PC(15 DOWNTO 12) & Address;

end Behavioral;
