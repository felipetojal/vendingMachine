// SPDX-License-Identifier: GPL-3.0
pragma solidity ^0.8.26;

contract VendingMachine {
    struct Item {
        string name;
        uint256 price;
        uint256 quant;
    }

    error OnlyOwnerAllowed(address sender);
    error NameNotAllowed(string name);
    error PriceNotAllowed(uint256 price);
    error QuantNotAllowed(uint256 quant);
    error InvalidQuantity(address buyer, string name, uint256 quantity);
    error NotEnoughFunds(
        address buyer,
        string name,
        uint256 quantity,
        uint256 priceSent,
        uint256 totalPrice
    );
    error ErrorCommitingTransaction(address buyer, uint256 totalPrice);
    error ErrorSendingChangeBack(address buyer, uint256 change);
    error ErrorWithdrawingCredits(address buyer);
    error ErrorNoCreditsAvailable(address buyer);

    event ItemAdded(
        string name,
        uint256 price,
        uint256 quant,
        uint256 timestamp
    );
    event ItemDeleted(string name, uint256 timestamp);
    event ItemUpdated(
        string name,
        uint256 price,
        uint256 quant,
        uint256 timestamp
    );
    event ItemSold(
        address buyer,
        string name,
        uint256 quantity,
        uint256 totalprice
    );
    event CreditsWithdrawn(address buyer, uint256 credits);

    mapping(string => Item) public stock;
    mapping(address => uint256) internal credits;

    address payable owner;

    constructor() {
        owner = payable(msg.sender);
    }

    modifier onlyOwner() {
        if (msg.sender != owner) {
            revert OnlyOwnerAllowed(msg.sender);
        }
        _;
    }

    function validateItemName(string calldata name) internal pure {
        if (bytes(name).length == 0) {
            revert NameNotAllowed(name);
        }
    }

    modifier validateName(string calldata name) {
        validateItemName(name);
        _;
    }

    function validateItemPrice(uint256 price) internal pure {
        if (price == 0) {
            revert PriceNotAllowed(price);
        }
    }

    function validateItemQuant(uint256 quant) internal pure {
        if (quant == 0) {
            revert QuantNotAllowed(quant);
        }
    }

    modifier validateItem(
        string calldata name,
        uint256 price,
        uint256 quant
    ) {
        validateItemName(name);
        validateItemPrice(price);
        validateItemQuant(quant);
        _;
    }

    function addItem(
        string calldata name,
        uint256 price,
        uint256 quant
    ) external onlyOwner validateItem(name, price, quant) {
        stock[name] = Item({name: name, price: price, quant: quant});
        emit ItemAdded(name, price, quant, block.timestamp);
    }

    function deleteItem(string calldata name) external onlyOwner {
        delete stock[name];
        emit ItemDeleted(name, block.timestamp);
    }

    function updateItem(
        string calldata name,
        uint256 price,
        uint256 quant
    ) external onlyOwner validateItem(name, price, quant) {
        stock[name].price = price;
        stock[name].quant = quant;
        emit ItemUpdated(name, price, quant, block.timestamp);
    }

    function buyItem(
        string calldata _name,
        uint256 _quant
    ) external payable validateName(_name) {
        Item storage item = stock[_name];

        if (item.quant < _quant) {
            revert InvalidQuantity(msg.sender, _name, _quant);
        }

        uint priceSent = msg.value;
        uint totalPrice = item.price * _quant;
        if (priceSent < totalPrice) {
            revert NotEnoughFunds(
                msg.sender,
                _name,
                _quant,
                priceSent,
                totalPrice
            );
        }

        item.quant -= _quant;

        // Instead of sending the sell value to the owner, we store
        // it in the credits of the contract and let the owner
        // retrieve it with the withdraw function.
        credits[owner] += totalPrice;

        // Change is not sent back directly to buyer. If buyer is not a payable
        // address, that amount would be lost. We store the change (credit) associated
        // to the address in a map. This way, an address is able to collect its credits.
        uint256 change = priceSent - totalPrice;
        credits[msg.sender] += change;

        emit ItemSold(msg.sender, _name, _quant, totalPrice);
    }

    function withdraw() external {
        uint256 credit = credits[msg.sender];
        if (credit == 0) {
            revert ErrorNoCreditsAvailable(msg.sender);
        }
        credits[msg.sender] = 0;

        (bool success, ) = payable(msg.sender).call{value: credit}("");
        if (!success) {
            revert ErrorWithdrawingCredits(msg.sender);
        }

        emit CreditsWithdrawn(msg.sender, credit);
    }
}
