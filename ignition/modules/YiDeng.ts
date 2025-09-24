import { buildModule } from '@nomicfoundation/hardhat-ignition/modules'

export default buildModule('YiDengModule', (m) => {
  const yiDeng = m.contract('YiDeng')

  return { yiDeng }
})
