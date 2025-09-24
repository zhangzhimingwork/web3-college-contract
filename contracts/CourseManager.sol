// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Permit.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

import "hardhat/console.sol";

contract CourseManager is Ownable, ReentrancyGuard {
    address public yiDengToken;

    struct Course {
        uint256 id;
        uint256 price; // 价格以YD代币计算
        bool isActive;
        address creator;
    }

    // 课程ID => 课程信息
    mapping(uint256 => Course) public courses;
    // 用户地址 => 课程ID => 是否已购买
    mapping(address => mapping(uint256 => bool)) public userCourses;
    // 课程ID => 购买该课程的用户数量
    mapping(uint256 => uint256) public coursePurchaseCount;
    // 存储所有课程ID的数组
    uint256[] public courseIds;
    // 课程ID
    uint256 private nextCourseId = 1;

    // 自定义错误
    error SignatureExpired(uint256 deadline, uint256 nowTime);
    error CourseNotExist(uint256 courseId);
    error CourseNotActive(uint256 courseId);
    error CourseAlreadyPurchased(uint256 courseId, address user);
    error InsufficientBalance(address user, uint256 balance, uint256 required);
    error TokenTransferFailed();

    event CourseCreated(
        uint256 indexed courseId,
        uint256 price,
        address indexed creator
    );
    event CoursePurchased(
        uint256 indexed courseId,
        address indexed buyer,
        uint256 price
    );
    event CourseStatusChanged(uint256 indexed courseId, bool isActive);

    constructor(address _yiDengToken) Ownable(msg.sender) {
        yiDengToken = _yiDengToken;
    }

    // 创建课程
    function createCourse(
        uint256 _price,
        address _creator
    ) public onlyOwner returns (uint256) {
        uint256 courseId = nextCourseId++;

        courses[courseId] = Course({
            id: courseId,
            price: _price,
            isActive: true,
            creator: _creator
        });

        courseIds.push(courseId);

        emit CourseCreated(courseId, _price, _creator);

        // 标记用户已购买课程
        userCourses[_creator][courseId] = true;
        coursePurchaseCount[courseId]++;

        emit CoursePurchased(courseId, _creator, _price);

        return courseId;
    }

    // 批量创建课程
    function createCourses(
        uint256[] calldata _prices,
        address[] calldata _creators
    ) external onlyOwner {
        if (_prices.length != _creators.length) {
            revert("Create Courses Error");
        }
        for (uint256 i = 0; i < _prices.length; i++) {
            createCourse(_prices[i], _creators[i]);
        }
    }

    // 普通购买课程 approve+transferFrom
    function purchaseCourse(uint256 _courseId) external nonReentrant {
        Course memory course = courses[_courseId];

        // 课程是否存在
        if (course.id == 0) revert CourseNotExist(_courseId);

        // 课程是否激活
        if (!course.isActive) revert CourseNotActive(_courseId);

        // 用户是否已购买
        if (userCourses[msg.sender][_courseId])
            revert CourseAlreadyPurchased(_courseId, msg.sender);

        // 检查余额
        uint256 balance = IERC20(yiDengToken).balanceOf(msg.sender);
        if (balance < course.price)
            revert InsufficientBalance(msg.sender, balance, course.price);

        // 转账
        bool success = IERC20(yiDengToken).transferFrom(
            msg.sender,
            course.creator,
            course.price
        );
        if (!success) revert TokenTransferFailed();

        // 标记用户已购买课程
        userCourses[msg.sender][_courseId] = true;
        coursePurchaseCount[_courseId]++;

        emit CoursePurchased(_courseId, msg.sender, course.price);
    }

    bytes32 private constant PERMIT_TYPEHASH =
        keccak256(
            "Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"
        );

    // 使用签名购买课程 permit+transferFrom
    function purchaseCourseWithSignature(
        uint256 _courseId,
        uint256 _deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external nonReentrant {
        // 签名是否过期
        if (block.timestamp > _deadline)
            revert SignatureExpired(_deadline, block.timestamp);

        Course memory course = courses[_courseId];

        // 课程是否存在
        if (course.id == 0) revert CourseNotExist(_courseId);

        // // 课程是否激活
        if (!course.isActive) revert CourseNotActive(_courseId);

        // 用户是否已购买
        if (userCourses[msg.sender][_courseId])
            revert CourseAlreadyPurchased(_courseId, msg.sender);

        // 检查余额
        uint256 balance = IERC20(yiDengToken).balanceOf(msg.sender);

        if (balance < course.price)
            revert InsufficientBalance(msg.sender, balance, course.price);

        // 验签授权
        IERC20Permit(yiDengToken).permit(
            msg.sender,
            address(this),
            course.price,
            _deadline,
            v,
            r,
            s
        );

        // 转账
        bool success = IERC20(yiDengToken).transferFrom(
            msg.sender,
            course.creator,
            course.price
        );
        if (!success) revert TokenTransferFailed();

        // 标记用户已购买课程
        userCourses[msg.sender][_courseId] = true;
        coursePurchaseCount[_courseId]++;

        emit CoursePurchased(_courseId, msg.sender, course.price);
    }

    // 查询用户是否已购买课程
    function hasPurchasedCourse(
        address _user,
        uint256 _courseId
    ) external view returns (bool) {
        return userCourses[_user][_courseId];
    }

    // 获取用户已购买的所有课程
    function getUserCourses(
        address _user
    ) external view returns (uint256[] memory) {
        uint256[] memory userCourseList = new uint256[](courseIds.length);
        uint256 count = 0;

        for (uint256 i = 0; i < courseIds.length; i++) {
            if (userCourses[_user][courseIds[i]]) {
                userCourseList[count] = courseIds[i];
                count++;
            }
        }

        uint256[] memory result = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            result[i] = userCourseList[i];
        }

        return result;
    }

    // 获取所有课程 ID
    function getAllCourseIds() external view returns (uint256[] memory) {
        return courseIds;
    }

    // 获取课程详情
    function getCourse(
        uint256 _courseId
    ) external view returns (Course memory) {
        return courses[_courseId];
    }

    // 设置课程状态
    function setCourseStatus(
        uint256 _courseId,
        bool _isActive
    ) external onlyOwner {
        if (courses[_courseId].id == 0) revert CourseNotExist(_courseId);
        courses[_courseId].isActive = _isActive;
        emit CourseStatusChanged(_courseId, _isActive);
    }

    function getChainId() external view returns (uint256) {
        return block.chainid;
    }
}
