defmodule ExOnvif.Devices.NetworkInterfaceSetConfiguration do
  @moduledoc """
  Schema for the network interface configuration used with SetNetworkInterfaces operation.
  """

  use Ecto.Schema

  import Ecto.Changeset
  import XmlBuilder

  alias ExOnvif.Devices.NetworkInterface.PrefixedIPAddress

  @type t :: %__MODULE__{}

  @primary_key false
  @derive Jason.Encoder
  embedded_schema do
    field(:enabled, :boolean)
    field(:mtu, :integer)

    embeds_one :ipv4, IPv4, primary_key: false, on_replace: :update do
      @derive Jason.Encoder
      field(:enabled, :boolean)
      field(:dhcp, :boolean)
      embeds_many(:manual, PrefixedIPAddress, on_replace: :delete)
    end
  end

  @doc """
  Create a new configuration.

      iex> ExOnvif.Devices.NetworkInterfaceSetConfiguration.new(%{
      ...>   ipv4: %{enabled: true, dhcp: false, manual: [%{address: "192.168.1.10", prefix_length: 24}]}
      ...> })
      {:ok,
       %ExOnvif.Devices.NetworkInterfaceSetConfiguration{
         enabled: nil,
         mtu: nil,
         ipv4: %ExOnvif.Devices.NetworkInterfaceSetConfiguration.IPv4{
           enabled: true,
           dhcp: false,
           manual: [
             %ExOnvif.Devices.NetworkInterface.PrefixedIPAddress{
               address: "192.168.1.10",
               prefix_length: 24
             }
           ]
         }
       }}
  """
  @spec new(map()) :: {:ok, t()} | {:error, Ecto.Changeset.t()}
  def new(attrs) do
    %__MODULE__{}
    |> changeset(attrs)
    |> apply_action(:validate)
  end

  def changeset(module, attrs) do
    module
    |> cast(attrs, [:enabled, :mtu])
    |> cast_embed(:ipv4, with: &ipv4_changeset/2)
  end

  @doc """
  Encode to XML.
  """
  @spec encode(t()) :: list()
  def encode(%__MODULE__{} = config) do
    [
      optional_element(:"tt:Enabled", config.enabled),
      optional_element(:"tt:MTU", config.mtu),
      encode_ipv4(config.ipv4)
    ]
    |> List.flatten()
  end

  defp ipv4_changeset(module, attrs) do
    module
    |> cast(attrs, [:enabled, :dhcp])
    |> cast_embed(:manual, with: &PrefixedIPAddress.changeset/2)
  end

  defp encode_ipv4(nil), do: []

  defp encode_ipv4(ipv4) do
    manual =
      Enum.map(ipv4.manual, fn address ->
        element(:"tt:Manual", [
          element(:"tt:Address", address.address),
          element(:"tt:PrefixLength", address.prefix_length)
        ])
      end)

    element(
      :"tt:IPv4",
      List.flatten([
        optional_element(:"tt:Enabled", ipv4.enabled),
        manual,
        optional_element(:"tt:DHCP", ipv4.dhcp)
      ])
    )
  end

  defp optional_element(_name, nil), do: []
  defp optional_element(name, value), do: element(name, value)
end
