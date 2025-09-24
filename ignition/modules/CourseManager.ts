import { buildModule } from '@nomicfoundation/hardhat-ignition/modules'

export default buildModule('CourseManagerModule', (m) => {
  const courseManager = m.contract('CourseManager', ['0x5FbDB2315678afecb367f032d93F642f64180aa3'])

  // 课程数据
  const prices = [
    100000000000000000000n, // 100 YD
    200000000000000000000n, // 200 YD
    150000000000000000000n, // 150 YD
    300000000000000000000n // 300 YD
  ]

  const creators = [
    '0x6A412d37F8AF1cB6A54e46bc4A5586DA99daC37F',
    '0xf39fd6e51aad88f6f4ce6ab8827279cfffb92266',
    '0x70997970c51812dc3a010c7d01b50e0d17dc79c8',
    '0x6A412d37F8AF1cB6A54e46bc4A5586DA99daC37F'
  ]

  // 批量创建课程
  m.call(courseManager, 'createCourses', [prices, creators], { id: 'batchCreateCourses' })

  return { courseManager }
})
